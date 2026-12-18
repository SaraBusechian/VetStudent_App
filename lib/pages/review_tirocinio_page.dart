import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class ReviewTirocinioPage extends StatefulWidget {
  const ReviewTirocinioPage({super.key});

  @override
  State<ReviewTirocinioPage> createState() => _ReviewTirocinioPageState();
}

class _ReviewTirocinioPageState extends State<ReviewTirocinioPage> {
  final Color primaryGreen = const Color(0xFF008240);
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _userRole = '';
  bool _isLoadingRole = true;

  // Stato locale per la selezione multipla (validazione cumulativa a fine periodo)
  final Set<String> _selectedDocIds = {};

  // Filtri per insegnamento e periodo (anno/semestre)
  String _selectedInsegnamentoFilter = 'Tutti';
  String _selectedPeriodoFilter = 'Tutti';

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    if (currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _userRole = doc.data()?['role'] ?? '';
          _isLoadingRole = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingRole = false);
    }
  }

  /// Approvazione singola (giorno per giorno)
  Future<void> _approvaSingola(DocumentSnapshot doc) async {
    await _approvaBatch([doc]);
  }

  /// Approvazione multipla in blocco (fine periodo)
  Future<void> _approvaBatch(List<DocumentSnapshot> docs) async {
    if (docs.isEmpty) return;
    final bool isTutor = _userRole == 'Tutor Aziendale';
    final WriteBatch batch = FirebaseFirestore.instance.batch();

    try {
      for (final doc in docs) {
        final data = doc.data() as Map<String, dynamic>;
        batch.update(doc.reference, {
          'status': isTutor ? 'TUTOR_APPROVED' : 'DOCENTE_APPROVED',
          if (isTutor) 'timestamp_tutor': FieldValue.serverTimestamp(),
          if (!isTutor) 'timestamp_docente': FieldValue.serverTimestamp(),
        });

        // Notifica al passaggio successivo
        final String? targetUserId = isTutor ? data['docenteId'] : data['studentId'];
        if (targetUserId != null && targetUserId.isNotEmpty) {
          final notifRef = FirebaseFirestore.instance.collection('notifiche').doc();
          batch.set(notifRef, {
            'userId': targetUserId,
            'title': isTutor ? 'Tirocinio pre-validato dal Tutor' : 'Attività di tirocinio approvata!',
            'body': isTutor
                ? '${data['studentName'] ?? 'Uno studente'} ha attività pronte per la firma finale.'
                : 'Le tue ore del registro di tirocinio sono state validate definitivamente.',
            'timestamp': FieldValue.serverTimestamp(),
            'letta': false,
          });
        }
      }

      await batch.commit();
      setState(() => _selectedDocIds.clear());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${docs.length} attività ${isTutor ? "pre-validate e inviate al Docente" : "validate definitivamente"}!'),
            backgroundColor: isTutor ? Colors.blue : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore durante la validazione: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  /// Rifiuto con nota di feedback obbligatoria
  void _showRejectDialog(DocumentSnapshot doc) {
    final noteCtrl = TextEditingController();
    final data = doc.data() as Map<String, dynamic>;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Richiedi Revisione Attività'),
        content: TextField(
          controller: noteCtrl,
          decoration: const InputDecoration(
            labelText: 'Motivo / Feedback per lo studente *',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              if (noteCtrl.text.trim().isEmpty) return;
              await doc.reference.update({
                'status': 'Da Revisionare',
                'feedbackNotes': noteCtrl.text.trim(),
              });
              await FirebaseFirestore.instance.collection('notifiche').add({
                'userId': data['studentId'],
                'title': 'Attività di tirocinio da revisionare',
                'body': 'Controlla le note lasciate dal $_userRole nel registro attività.',
                'timestamp': FieldValue.serverTimestamp(),
                'letta': false,
              });
              if (mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Attività rimandata allo studente.'), backgroundColor: Colors.orange),
                );
              }
            },
            child: const Text('Conferma Rifiuto'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingRole) {
      return Center(child: CircularProgressIndicator(color: primaryGreen));
    }

    final bool isTutor = _userRole == 'Tutor Aziendale';
    final String statusToWatch = isTutor ? 'PENDING_TUTOR' : 'TUTOR_APPROVED';
    final String fieldToWatch = isTutor ? 'tutorId' : 'docenteId';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Validazione Registro Tirocinio'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('tirocinio_logs')
            .where('status', isEqualTo: statusToWatch)
            .where(fieldToWatch, isEqualTo: currentUser?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: primaryGreen));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('Nessuna attività di tirocinio in attesa di firma.', style: TextStyle(color: Colors.grey, fontSize: 16)),
            );
          }

          final allDocs = snapshot.data!.docs;

          // Estrazione dinamica delle opzioni di filtro dai log presenti in coda
          final Set<String> insegnamenti = {'Tutti'};
          final Set<String> periodi = {'Tutti'};
          for (final d in allDocs) {
            final data = d.data() as Map<String, dynamic>;
            final String ins = (data['insegnamento'] ?? '').toString();
            if (ins.isNotEmpty) insegnamenti.add(ins);
            if (data['annoDiCorso'] != null && data['semestre'] != null) {
              periodi.add('${data['annoDiCorso']}° Anno - ${data['semestre']}');
            }
          }

          final String activeInsFilter = insegnamenti.contains(_selectedInsegnamentoFilter) ? _selectedInsegnamentoFilter : 'Tutti';
          final String activePerFilter = periodi.contains(_selectedPeriodoFilter) ? _selectedPeriodoFilter : 'Tutti';

          final docs = allDocs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final bool matchIns = activeInsFilter == 'Tutti' || (data['insegnamento'] ?? '') == activeInsFilter;
            final String perLabel = (data['annoDiCorso'] != null && data['semestre'] != null)
                ? '${data['annoDiCorso']}° Anno - ${data['semestre']}'
                : '';
            final bool matchPer = activePerFilter == 'Tutti' || perLabel == activePerFilter;
            return matchIns && matchPer;
          }).toList();

          final visibleIds = docs.map((d) => d.id).toSet();
          final bool allVisibleSelected = visibleIds.isNotEmpty && visibleIds.every(_selectedDocIds.contains);
          final selectedDocs = docs.where((d) => _selectedDocIds.contains(d.id)).toList();
          final int selectedHours = selectedDocs.fold<int>(
            0,
                (sum, d) => sum + ((d.data() as Map<String, dynamic>)['hours'] as int? ?? 0),
          );

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 950),
              child: Column(
                children: [
                  // FILTRI PER INSEGNAMENTO E ANNO/SEMESTRE
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 300,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: activeInsFilter,
                            decoration: const InputDecoration(
                              labelText: 'Filtra per Insegnamento',
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            items: insegnamenti
                                .map((ins) => DropdownMenuItem(value: ins, child: Text(ins, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (val) => setState(() => _selectedInsegnamentoFilter = val ?? 'Tutti'),
                          ),
                        ),
                        SizedBox(
                          width: 240,
                          child: DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: activePerFilter,
                            decoration: const InputDecoration(
                              labelText: 'Filtra per Anno / Semestre',
                              border: OutlineInputBorder(),
                              filled: true,
                              fillColor: Colors.white,
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                            items: periodi
                                .map((per) => DropdownMenuItem(value: per, child: Text(per, overflow: TextOverflow.ellipsis)))
                                .toList(),
                            onChanged: (val) => setState(() => _selectedPeriodoFilter = val ?? 'Tutti'),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // BARRA DI VALIDAZIONE CUMULATIVA (FINE PERIODO)
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Checkbox(
                              value: allVisibleSelected,
                              activeColor: primaryGreen,
                              onChanged: visibleIds.isEmpty
                                  ? null
                                  : (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedDocIds.addAll(visibleIds);
                                  } else {
                                    _selectedDocIds.removeAll(visibleIds);
                                  }
                                });
                              },
                            ),
                            Text(
                              selectedDocs.isEmpty
                                  ? 'Seleziona più giornate per firmare in blocco a fine periodo'
                                  : '${selectedDocs.length} giornate selezionate ($selectedHours h)',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: selectedDocs.isEmpty ? null : () => _approvaBatch(selectedDocs),
                          icon: const Icon(Icons.done_all, size: 18),
                          label: const Text('Firma selezionate'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryGreen,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ELENCO ATTIVITÀ (con azioni anche giorno per giorno)
                  Expanded(
                    child: docs.isEmpty
                        ? const Center(
                      child: Text('Nessuna attività per i filtri selezionati.', style: TextStyle(color: Colors.grey)),
                    )
                        : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final doc = docs[index];
                        final data = doc.data() as Map<String, dynamic>;
                        final bool isSelected = _selectedDocIds.contains(doc.id);
                        final String dateStr = data['date'] != null
                            ? DateFormat('dd/MM/yyyy').format((data['date'] as Timestamp).toDate())
                            : '-';

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: isSelected ? primaryGreen : Colors.grey.shade200, width: isSelected ? 1.5 : 1),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: isSelected,
                                  activeColor: primaryGreen,
                                  onChanged: (val) {
                                    setState(() {
                                      if (val == true) {
                                        _selectedDocIds.add(doc.id);
                                      } else {
                                        _selectedDocIds.remove(doc.id);
                                      }
                                    });
                                  },
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(FontAwesomeIcons.clock, size: 14, color: primaryGreen),
                                          const SizedBox(width: 6),
                                          Text(
                                            '${data['activityType'] ?? 'Attività'} — ${data['hours'] ?? 0}h',
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          ),
                                        ],
                                      ),
                                      if (data['insegnamento'] != null || data['annoDiCorso'] != null) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          '${data['insegnamento'] ?? 'Insegnamento N/D'}'
                                              '${data['annoDiCorso'] != null ? ' • ${data['annoDiCorso']}° Anno' : ''}'
                                              '${data['semestre'] != null ? ' (${data['semestre']})' : ''}',
                                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: primaryGreen),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        'Studente: ${data['studentName'] ?? data['studentEmail'] ?? 'N/D'}  |  Data: $dateStr  |  Luogo: ${data['location'] ?? 'N/D'}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(data['description'] ?? '', style: const TextStyle(fontStyle: FontStyle.italic)),
                                      const SizedBox(height: 10),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          OutlinedButton.icon(
                                            onPressed: () => _showRejectDialog(doc),
                                            icon: const Icon(Icons.close, size: 16, color: Colors.red),
                                            label: const Text('Rifiuta'),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.red,
                                              side: const BorderSide(color: Colors.red),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          ElevatedButton.icon(
                                            onPressed: () => _approvaSingola(doc),
                                            icon: const Icon(Icons.check, size: 16),
                                            label: const Text('Firma giorno'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primaryGreen,
                                              foregroundColor: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
