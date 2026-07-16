import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class OsceEvaluationPage extends StatefulWidget {
  const OsceEvaluationPage({super.key});

  @override
  State<OsceEvaluationPage> createState() => _OsceEvaluationPageState();
}

class _OsceEvaluationPageState extends State<OsceEvaluationPage> {
  // Identificativo studente selezionato
  String? _selectedStudentIdentifier;

  // Variabili gestione stazione
  String? _selectedStationId;
  String? _selectedStationTitle;
  Map<String, bool> _criteria = {};

  final _notesController = TextEditingController();
  bool _isLoading = false;

  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  Future<void> _submitEvaluation() async {
    if (_selectedStationId == null || _criteria.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleziona una stazione e verifica i criteri.')));
      return;
    }
    if (_selectedStudentIdentifier == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Devi selezionare uno studente.')));
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;

    try {
      int score = 0;
      // Punteggio reale basato sui check positivi (1 punto ciascuno)
      score = _criteria.values.where((v) => v).length;

      await FirebaseFirestore.instance.collection('osce_evaluations').add({
        'studentIdentifier': _selectedStudentIdentifier, // Email o Matricola
        'stationId': _selectedStationId,
        'stationTitle': _selectedStationTitle,
        'criteria': _criteria,
        'totalScore': score,
        'examinerId': user?.uid,
        'examinerName': user?.email,
        'notes': _notesController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Reset Form
      setState(() {
        _criteria.updateAll((key, value) => false);
        _notesController.clear();
        _selectedStudentIdentifier = null;
        _selectedStationId = null;
        _selectedStationTitle = null;
        _criteria.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: const Text('Valutazione OSCE salvata con successo!'), backgroundColor: primaryGreen));
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- HEADER ---
        const Text(
          'Valutazione Pratica (OSCE)',
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF008240)),
        ),
        const SizedBox(height: 8),
        Text(
          'Compila la checklist di valutazione durante l\'esame pratico dello studente.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- COLONNA SX: SETUP ESAME ---
              Expanded(
                flex: 4,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Row(
                          children: [
                            Icon(FontAwesomeIcons.userGraduate, color: Colors.blueGrey),
                            SizedBox(width: 12),
                            Text("1. Impostazioni Esame", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const Divider(height: 32),

                        // Dropdown Stazioni
                        const Text("Seleziona Stazione:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 8),
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('osce_templates').orderBy('createdAt', descending: true).snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) return const LinearProgressIndicator();

                            var stations = snapshot.data!.docs;
                            if (stations.isEmpty) return const Text("Nessuna stazione disponibile nel database.", style: TextStyle(color: Colors.red));

                            return DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _selectedStationId,
                              decoration: InputDecoration(
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  filled: true,
                                  fillColor: Colors.grey.shade50
                              ),
                              hint: const Text("Scegli stazione esame..."),
                              items: stations.map((doc) {
                                var data = doc.data() as Map<String, dynamic>;
                                return DropdownMenuItem<String>(
                                  value: doc.id,
                                  child: Text(data['title'] ?? 'Senza Titolo', overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (v) {
                                setState(() {
                                  _selectedStationId = v;
                                  final selectedDoc = stations.firstWhere((doc) => doc.id == v);
                                  final data = selectedDoc.data() as Map<String, dynamic>;
                                  _selectedStationTitle = data['title'];

                                  _criteria = {};
                                  List<dynamic> steps = data['steps'] ?? [];
                                  for (var step in steps) {
                                    _criteria[step['description']] = false;
                                  }
                                });
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        // Dropdown Studenti
                        const Text("Studente Esaminato:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 8),
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Studente').snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) return const SizedBox.shrink();

                            var students = snapshot.data!.docs;
                            return DropdownButtonFormField<String>(
                              isExpanded: true,
                              value: _selectedStudentIdentifier,
                              decoration: InputDecoration(
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  prefixIcon: const Icon(Icons.person_search),
                                  filled: true,
                                  fillColor: Colors.grey.shade50
                              ),
                              hint: const Text("Cerca studente da valutare..."),
                              items: students.map((doc) {
                                var data = doc.data() as Map<String, dynamic>;
                                String label = "${data['cognome'] ?? ''} ${data['nome'] ?? ''} (${data['email']})".trim();
                                return DropdownMenuItem<String>(
                                  value: data['email'],
                                  child: Text(label, overflow: TextOverflow.ellipsis),
                                );
                              }).toList(),
                              onChanged: (v) => setState(() => _selectedStudentIdentifier = v),
                            );
                          },
                        ),
                        const SizedBox(height: 24),

                        const Text("Note Aggiuntive Esaminatore:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _notesController,
                          decoration: InputDecoration(
                              hintText: 'Es. Lo studente ha esitato durante il passaggio 3...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              filled: true,
                              fillColor: Colors.grey.shade50
                          ),
                          maxLines: 4,
                        ),

                        const Spacer(),
                        SizedBox(
                          height: 55,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _submitEvaluation,
                            icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.save_alt, color: Colors.white),
                            label: Text(_isLoading ? 'SALVATAGGIO...' : 'CONFERMA VALUTAZIONE', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryGreen,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 24),

              // --- COLONNA DX: CHECKLIST ---
              Expanded(
                flex: 5,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              children: [
                                Icon(FontAwesomeIcons.listCheck, color: Colors.blueGrey),
                                SizedBox(width: 12),
                                Text("2. Checklist Valutazione", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            if (_selectedStationId != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(color: primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                child: Text(
                                    "Punti: ${_criteria.values.where((v) => v).length} / ${_criteria.length}",
                                    style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen, fontSize: 16)
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 32),

                        if (_selectedStationId == null)
                          const Expanded(
                            child: Center(
                              child: Text(
                                "Seleziona una stazione a sinistra per caricare la checklist.",
                                style: TextStyle(color: Colors.grey, fontSize: 16, fontStyle: FontStyle.italic),
                              ),
                            ),
                          )
                        else if (_criteria.isEmpty)
                          const Expanded(
                            child: Center(
                              child: Text(
                                "Nessun criterio definito per questa stazione.",
                                style: TextStyle(color: Colors.red, fontSize: 16),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: ListView.builder(
                              itemCount: _criteria.keys.length,
                              itemBuilder: (context, index) {
                                String key = _criteria.keys.elementAt(index);
                                bool isChecked = _criteria[key]!;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  color: isChecked ? Colors.green.shade50 : Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: BorderSide(color: isChecked ? Colors.green.shade300 : Colors.grey.shade300)
                                  ),
                                  child: CheckboxListTile(
                                    title: Text(key, style: TextStyle(fontWeight: isChecked ? FontWeight.bold : FontWeight.normal)),
                                    value: isChecked,
                                    activeColor: primaryGreen,
                                    onChanged: (bool? value) {
                                      setState(() {
                                        _criteria[key] = value ?? false;
                                      });
                                    },
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}