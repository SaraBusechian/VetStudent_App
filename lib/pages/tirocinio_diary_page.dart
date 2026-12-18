import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class TirocinioDiaryPage extends StatefulWidget {
  const TirocinioDiaryPage({super.key});

  @override
  State<TirocinioDiaryPage> createState() => _TirocinioDiaryPageState();
}

class _TirocinioDiaryPageState extends State<TirocinioDiaryPage> {
  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  void _openAddDiaryEntryDialog() {
    showDialog(
      context: context,
      builder: (context) => const _AddDiaryEntryDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Diario del Tirocinio'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(FontAwesomeIcons.bookOpenReader, size: 32, color: primaryGreen),
                        const SizedBox(width: 12),
                        const Text(
                          "Libretto Attività Pratiche",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Registra qui tutte le ore e le attività svolte durante il tirocinio (es. Turni in stalla, Macello, Laboratorio, Eventi, Attività pratiche).",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              ),

              // Lista delle giornate registrate
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tirocinio_logs')
                      .where('studentId', isEqualTo: user.uid)
                      .orderBy('date', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(FontAwesomeIcons.clipboardList, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text("Nessuna attività registrata nel diario.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }

                    final docs = snapshot.data!.docs;

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;

                        final String status = data['status'] ?? 'In attesa';
                        Color statusColor = Colors.orange;
                        IconData statusIcon = Icons.hourglass_empty;

                        if (status == 'TUTOR_APPROVED') {
                          statusColor = Colors.blue;
                          statusIcon = Icons.hourglass_bottom;
                        } else if (status == 'Approvato' || status == 'DOCENTE_APPROVED') {
                          statusColor = Colors.green;
                          statusIcon = Icons.check_circle;
                        } else if (status == 'Da Revisionare' || status == 'Rifiutato') {
                          statusColor = Colors.red;
                          statusIcon = Icons.error_outline;
                        }
                        final String statusLabel = status == 'PENDING_TUTOR'
                            ? 'Attesa Tutor'
                            : status == 'TUTOR_APPROVED'
                            ? 'Attesa Docente'
                            : status == 'DOCENTE_APPROVED'
                            ? 'Approvato'
                            : status;

                        final DateTime date = (data['date'] as Timestamp).toDate();

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                "${data['hours']}h",
                                style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen, fontSize: 16),
                              ),
                            ),
                            title: Text(data['activityType'] ?? 'Attività', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (data['insegnamento'] != null && data['insegnamento'].toString().isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    "${data['insegnamento']}"
                                        "${data['annoDiCorso'] != null ? ' • ${data['annoDiCorso']}° Anno' : ''}"
                                        "${data['semestre'] != null ? ' (${data['semestre']})' : ''}",
                                    style: TextStyle(color: primaryGreen, fontWeight: FontWeight.w600, fontSize: 12),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text("Data: ${DateFormat('dd/MM/yyyy').format(date)} | Luogo: ${data['location']}"),
                                const SizedBox(height: 8),
                                Text(data['description'] ?? '', style: const TextStyle(fontStyle: FontStyle.italic)),
                                if (status == 'Da Revisionare' && data['feedbackNotes'] != null && data['feedbackNotes'].toString().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text('Nota: ${data['feedbackNotes']}', style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.w600)),
                                ],
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(statusIcon, color: statusColor),
                                const SizedBox(height: 4),
                                Text(statusLabel, style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDiaryEntryDialog,
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("AGGIUNGI GIORNATA"),
      ),
    );
  }
}

class _AddDiaryEntryDialog extends StatefulWidget {
  const _AddDiaryEntryDialog();

  @override
  State<_AddDiaryEntryDialog> createState() => _AddDiaryEntryDialogState();
}

class _AddDiaryEntryDialogState extends State<_AddDiaryEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingCatalog = true;
  bool _usingFallbackCatalog = false;

  DateTime? _selectedDate;
  final _hoursController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  // Contesto didattico per vincolare il docente di riferimento
  int _selectedAnno = 1;
  String _selectedSemestre = '1° Semestre';
  final List<String> _semestri = ['1° Semestre', '2° Semestre', 'Annuale'];
  String? _selectedInsegnamentoId;
  String? _selectedInsegnamentoNome;

  String? _selectedTutorId;
  String? _selectedDocenteId;
  String? _selectedDocenteName;
  bool _isDocenteLocked = false;
  List<String> _allowedDocenteIds = [];

  List<Map<String, dynamic>> _insegnamentiCatalog = [];
  List<Map<String, String>> _docentiList = [];

  // Fallback dimostrativo se la collezione Firestore 'insegnamenti' è ancora vuota
  final List<Map<String, dynamic>> _fallbackInsegnamenti = [
    {'id': 'demo_1_1', 'nome': 'Anatomia degli Animali Domestici I', 'anno': 1, 'semestre': '1° Semestre'},
    {'id': 'demo_1_2', 'nome': 'Etologia e Benessere Animale', 'anno': 1, 'semestre': '2° Semestre'},
    {'id': 'demo_2_1', 'nome': 'Fisiologia Veterinaria', 'anno': 2, 'semestre': '1° Semestre'},
    {'id': 'demo_2_2', 'nome': 'Zootecnia e Alimentazione Animale', 'anno': 2, 'semestre': '2° Semestre'},
    {'id': 'demo_3_1', 'nome': 'Patologia Generale e Anatomia Patologica', 'anno': 3, 'semestre': '1° Semestre'},
    {'id': 'demo_3_2', 'nome': 'Farmacologia e Tossicologia Veterinaria', 'anno': 3, 'semestre': '2° Semestre'},
    {'id': 'demo_4_1', 'nome': 'Medicina Interna Veterinaria', 'anno': 4, 'semestre': '1° Semestre'},
    {'id': 'demo_4_2', 'nome': 'Malattie Infettive e Profilassi', 'anno': 4, 'semestre': '2° Semestre'},
    {'id': 'demo_5_1', 'nome': 'Clinica Medica e Chirurgica', 'anno': 5, 'semestre': '1° Semestre'},
    {'id': 'demo_5_2', 'nome': 'Ispezione degli Alimenti di Origine Animale', 'anno': 5, 'semestre': '2° Semestre'},
    {'id': 'demo_6_ann', 'nome': 'Tirocinio Pratico-Applicativo / Tesi', 'anno': 6, 'semestre': 'Annuale'},
  ];

  String _selectedActivityType = 'Ispezione Alimenti (Macello)';
  final List<String> _activityTypes = [
    'Ispezione Alimenti (Macello)',
    'Manifestazione / Evento Sportivo',
    'Turno Stalla / Allevamento',
    'Laboratorio / Ricerca',
    'Necroscopia',
    'Altro'
  ];

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    _loadInitialCatalog();
  }

  /// Carica anno di corso dello studente, elenco docenti e catalogo 'insegnamenti'
  Future<void> _loadInitialCatalog() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      int annoProfilo = 1;

      if (user != null) {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (userDoc.exists && userDoc.data() != null) {
          final annoRaw = userDoc.data()!['annoDiCorso'];
          final parsed = annoRaw is int ? annoRaw : int.tryParse(annoRaw?.toString() ?? '');
          if (parsed != null && parsed >= 1 && parsed <= 6) {
            annoProfilo = parsed;
          }
        }
      }

      final docentiSnap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'Docente')
          .get();

      final docenti = docentiSnap.docs.map((doc) {
        final data = doc.data();
        final nome = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
        final label = nome.isEmpty ? (data['email'] ?? 'Docente').toString() : 'Prof. $nome';
        return {'id': doc.id, 'label': label};
      }).toList();

      List<Map<String, dynamic>> catalog = [];
      bool usingFallback = false;

      try {
        final insSnap = await FirebaseFirestore.instance.collection('insegnamenti').get();
        if (insSnap.docs.isNotEmpty) {
          catalog = insSnap.docs.map((doc) {
            final data = doc.data();
            final annoRaw = data['anno'];
            final int annoVal = annoRaw is int ? annoRaw : (int.tryParse(annoRaw?.toString() ?? '') ?? 1);
            return {
              'id': doc.id,
              'nome': (data['nome'] ?? 'Insegnamento').toString(),
              'anno': annoVal,
              'semestre': (data['semestre'] ?? 'Annuale').toString(),
              'docenteId': data['docenteId']?.toString(),
              'docenteName': data['docenteName']?.toString(),
              'docenteIds': data['docenteIds'] is List
                  ? List<String>.from((data['docenteIds'] as List).map((e) => e.toString()))
                  : <String>[],
            };
          }).toList();
        } else {
          catalog = _fallbackInsegnamenti;
          usingFallback = true;
        }
      } catch (_) {
        catalog = _fallbackInsegnamenti;
        usingFallback = true;
      }

      if (!mounted) return;
      setState(() {
        _selectedAnno = annoProfilo;
        _docentiList = docenti;
        _insegnamentiCatalog = catalog;
        _usingFallbackCatalog = usingFallback;
        _isLoadingCatalog = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _insegnamentiCatalog = _fallbackInsegnamenti;
        _usingFallbackCatalog = true;
        _isLoadingCatalog = false;
      });
    }
  }

  List<Map<String, dynamic>> _getFilteredInsegnamenti() {
    return _insegnamentiCatalog.where((item) {
      final bool matchAnno = item['anno'] == _selectedAnno;
      final String itemSem = (item['semestre'] ?? 'Annuale').toString();
      final bool matchSem = _selectedSemestre == 'Annuale' || itemSem == _selectedSemestre || itemSem == 'Annuale';
      return matchAnno && matchSem;
    }).toList();
  }

  String _getDocenteLabel(String uid) {
    final match = _docentiList.where((d) => d['id'] == uid);
    if (match.isNotEmpty) return match.first['label'] ?? uid;
    return 'Docente assegnato';
  }

  void _resetInsegnamentoAndDocente() {
    _selectedInsegnamentoId = null;
    _selectedInsegnamentoNome = null;
    _selectedDocenteId = null;
    _selectedDocenteName = null;
    _isDocenteLocked = false;
    _allowedDocenteIds = [];
  }

  /// Quando lo studente sceglie un insegnamento, vincola automaticamente il docente associato
  void _onInsegnamentoSelected(String? insId) {
    if (insId == null) {
      setState(_resetInsegnamentoAndDocente);
      return;
    }

    final item = _insegnamentiCatalog.firstWhere(
          (e) => e['id'] == insId,
      orElse: () => <String, dynamic>{},
    );
    if (item.isEmpty) return;

    final List<String> allowedIds = [];
    if (item['docenteIds'] is List) {
      for (final id in (item['docenteIds'] as List)) {
        final s = id.toString().trim();
        if (s.isNotEmpty && !allowedIds.contains(s)) allowedIds.add(s);
      }
    }
    final String singleId = (item['docenteId'] ?? '').toString().trim();
    if (singleId.isNotEmpty && !allowedIds.contains(singleId)) {
      allowedIds.add(singleId);
    }

    setState(() {
      _selectedInsegnamentoId = insId;
      _selectedInsegnamentoNome = item['nome']?.toString();

      if (allowedIds.length == 1) {
        // Blocco rigido sul docente titolare dell'insegnamento
        _selectedDocenteId = allowedIds.first;
        _selectedDocenteName = (item['docenteName']?.toString().isNotEmpty == true)
            ? item['docenteName'].toString()
            : _getDocenteLabel(allowedIds.first);
        _allowedDocenteIds = allowedIds;
        _isDocenteLocked = true;
      } else if (allowedIds.length > 1) {
        // Co-titolari: scelta ristretta solo ai docenti del corso
        _allowedDocenteIds = allowedIds;
        _selectedDocenteId = null;
        _selectedDocenteName = null;
        _isDocenteLocked = false;
      } else {
        // Fallback demo se la materia non ha ancora un docenteId associato su DB
        _allowedDocenteIds = [];
        _selectedDocenteId = null;
        _selectedDocenteName = null;
        _isDocenteLocked = false;
      }
    });
  }

  @override
  void dispose() {
    _hoursController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(), // Non si possono registrare giorni futuri
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null || _selectedInsegnamentoId == null || _selectedDocenteId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleziona data, insegnamento e docente di riferimento.'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser!;
    final bool hasTutor = _selectedTutorId != null && _selectedTutorId!.isNotEmpty;

    try {
      await FirebaseFirestore.instance.collection('tirocinio_logs').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'studentName': user.email?.split('@')[0] ?? 'Studente',
        'annoDiCorso': _selectedAnno,
        'semestre': _selectedSemestre,
        'insegnamentoId': _selectedInsegnamentoId,
        'insegnamento': _selectedInsegnamentoNome,
        'date': Timestamp.fromDate(_selectedDate!),
        'hours': int.parse(_hoursController.text.trim()),
        'activityType': _selectedActivityType,
        'location': _locationController.text.trim(),
        'description': _descriptionController.text.trim(),
        'tutorId': _selectedTutorId,
        'docenteId': _selectedDocenteId,
        'docenteName': _selectedDocenteName,
        'status': hasTutor ? 'PENDING_TUTOR' : 'TUTOR_APPROVED',
        'createdAt': FieldValue.serverTimestamp(),
      });

      final String notifyTarget = hasTutor ? _selectedTutorId! : _selectedDocenteId!;
      await FirebaseFirestore.instance.collection('notifiche').add({
        'userId': notifyTarget,
        'title': hasTutor ? 'Nuova attività tirocinio' : 'Attività tirocinio (No Tutor)',
        'body': 'Richiesta firma per $_selectedInsegnamentoNome ($_selectedActivityType).',
        'timestamp': FieldValue.serverTimestamp(),
        'letta': false,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Giornata registrata con successo!'), backgroundColor: Colors.green));
        Navigator.pop(context); // Chiude il dialog
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredInsegnamenti = _getFilteredInsegnamenti();
    final availableDocenti = _allowedDocenteIds.isNotEmpty
        ? _docentiList.where((d) => _allowedDocenteIds.contains(d['id'])).toList()
        : _docentiList;

    return AlertDialog(
      backgroundColor: const Color(0xFFF8FAFC),
      title: Text("Registra Attività", style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: SizedBox(
        width: 500, // Comodo su Web
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_isLoadingCatalog) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 16),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          value: _selectedAnno,
                          decoration: const InputDecoration(
                            labelText: 'Anno di Corso *',
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: [1, 2, 3, 4, 5, 6]
                              .map((a) => DropdownMenuItem<int>(value: a, child: Text('$a° Anno')))
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedAnno = val;
                              _resetInsegnamentoAndDocente();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: _selectedSemestre,
                          decoration: const InputDecoration(
                            labelText: 'Semestre *',
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          items: _semestri
                              .map((s) => DropdownMenuItem<String>(value: s, child: Text(s, overflow: TextOverflow.ellipsis)))
                              .toList(),
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedSemestre = val;
                              _resetInsegnamentoAndDocente();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: filteredInsegnamenti.any((e) => e['id'] == _selectedInsegnamentoId)
                        ? _selectedInsegnamentoId
                        : null,
                    decoration: const InputDecoration(
                      labelText: 'Insegnamento di riferimento *',
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: filteredInsegnamenti
                        .map((e) => DropdownMenuItem<String>(
                      value: e['id'].toString(),
                      child: Text(e['nome'].toString(), overflow: TextOverflow.ellipsis),
                    ))
                        .toList(),
                    onChanged: _onInsegnamentoSelected,
                    validator: (v) => v == null ? 'Seleziona l\'insegnamento' : null,
                  ),
                  const SizedBox(height: 16),
                ],
                DropdownButtonFormField<String>(
                  value: _selectedActivityType,
                  decoration: const InputDecoration(labelText: 'Tipo di Attività *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                  items: _activityTypes.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                  onChanged: (val) => setState(() => _selectedActivityType = val!),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(4)),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, color: Colors.grey, size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_selectedDate == null ? 'Data Attività *' : DateFormat('dd/MM/yyyy').format(_selectedDate!))),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _hoursController,
                        decoration: const InputDecoration(labelText: 'Ore fatte *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white, suffixText: 'h'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Min 1h',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(labelText: 'Luogo / Struttura *', hintText: 'Es. Macello di zona, Fiera di Roma', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                  validator: (v) => v!.isEmpty ? 'Obbligatorio' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Descrizione Attività',
                    hintText: 'Cosa hai fatto nello specifico? (Es. Ispezione carcasse, controllo chip e passaporti...)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  validator: (v) => v!.isEmpty ? 'Obbligatorio' : null,
                ),
                const SizedBox(height: 16),

                FutureBuilder<QuerySnapshot>(
                  future: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Tutor Aziendale').get(),
                  builder: (context, snapshot) {
                    final List<DropdownMenuItem<String?>> items = [
                      const DropdownMenuItem<String?>(value: null, child: Text('Nessun Tutor (Invia diretto al Docente)', style: TextStyle(color: Colors.grey))),
                    ];
                    if (snapshot.hasData) {
                      items.addAll(snapshot.data!.docs.map((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final String label = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                        return DropdownMenuItem<String?>(
                          value: doc.id,
                          child: Text('Tutor: ${label.isEmpty ? data['email'] : label}', overflow: TextOverflow.ellipsis),
                        );
                      }));
                    }
                    return DropdownButtonFormField<String?>(
                      isExpanded: true,
                      value: _selectedTutorId,
                      decoration: const InputDecoration(labelText: 'Tutor Aziendale (Opzionale)', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                      items: items,
                      onChanged: (v) => setState(() => _selectedTutorId = v),
                    );
                  },
                ),
                const SizedBox(height: 16),

                if (_isDocenteLocked && _selectedDocenteId != null)
                  InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Docente di riferimento (Vincolato) *',
                      prefixIcon: Icon(Icons.lock, color: primaryGreen),
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: primaryGreen.withOpacity(0.06),
                    ),
                    child: Text(
                      _selectedDocenteName ?? _getDocenteLabel(_selectedDocenteId!),
                      style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen),
                      overflow: TextOverflow.ellipsis,
                    ),
                  )
                else
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: availableDocenti.any((d) => d['id'] == _selectedDocenteId)
                        ? _selectedDocenteId
                        : null,
                    decoration: InputDecoration(
                      labelText: _allowedDocenteIds.length > 1
                          ? 'Docente del corso (Co-titolari) *'
                          : 'Docente di riferimento *',
                      helperText: _usingFallbackCatalog
                          ? 'In produzione sarà bloccato automaticamente dall\'insegnamento.'
                          : null,
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: availableDocenti.map((doc) {
                      return DropdownMenuItem<String>(
                        value: doc['id'],
                        child: Text(doc['label'] ?? 'Docente', overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedDocenteId = v;
                        _selectedDocenteName = v != null ? _getDocenteLabel(v) : null;
                      });
                    },
                    validator: (v) => v == null ? 'Obbligatorio' : null,
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: _isLoading ? null : _saveEntry,
          icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.save, color: Colors.white, size: 18),
          label: Text(_isLoading ? "Salvataggio..." : "SALVA GIORNATA", style: const TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
        )
      ],
    );
  }
}