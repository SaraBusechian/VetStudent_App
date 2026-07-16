import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

class StudentLogbookWeb extends StatefulWidget {
  const StudentLogbookWeb({super.key});

  @override
  State<StudentLogbookWeb> createState() => _StudentLogbookWebState();
}

class _StudentLogbookWebState extends State<StudentLogbookWeb> {
  String _searchQuery = "";
  String _statusFilter = "Tutte";
  final Color primaryGreen = const Color(0xFF008240);

  List<Map<String, String>> _competenze = [];
  bool _isLoadingCompetenze = true;

  final String _competenzeUrl = 'https://sarabusechian.github.io/Risorse_medicina_interna_veterinaria/competenze_fnovi.json';

  final List<Map<String, String>> _fallbackCompetenze = [
    {'id': '1.1', 'descrizione': 'Agire in modo da dimostrare la comprensione del quadro etico e legale all\'interno del quale i veterinari devono operare.'},
    {'id': '1.2', 'descrizione': 'Comprendere i metodi di ricerca scientifica e l\'attuazione delle 3R (Replacement, Reduction, Refinement).'},
    {'id': '1.3', 'descrizione': 'Comunicare in modo efficace con i clienti, il pubblico e i colleghi, ottenendo il consenso informato.'}
  ];

  @override
  void initState() {
    super.initState();
    _fetchCompetenze();
  }

  Future<void> _fetchCompetenze() async {
    try {
      final response = await http.get(Uri.parse(_competenzeUrl));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        if (mounted) {
          setState(() {
            _competenze = data.map((item) => {
              'id': item['id'].toString(),
              'descrizione': item['descrizione'].toString()
            }).toList();
            _isLoadingCompetenze = false;
          });
        }
      } else {
        _useFallback();
      }
    } catch (e) {
      _useFallback();
    }
  }

  void _useFallback() {
    if (mounted) {
      setState(() {
        _competenze = _fallbackCompetenze;
        _isLoadingCompetenze = false;
      });
    }
  }

  void _apriDialogRichiesta(String compId, String compDesc) {
    DateTime? selectedDate = DateTime.now();
    final luogoCtrl = TextEditingController();
    final altroCtrl = TextEditingController();
    String? selectedTutorId;
    String? selectedDocenteId;
    String selectedActivityType = 'Attività Pratica';

    final List<String> activityOptions = ['Attività Pratica', 'Tirocinio', 'Altro'];

    showDialog(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
              builder: (context, setStateDialog) {
                return AlertDialog(
                  title: Text('Richiesta Convalida - $compId', style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold)),
                  content: SizedBox(
                    width: 400,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(compDesc, style: const TextStyle(fontSize: 13, color: Colors.grey)),
                          const SizedBox(height: 24),
                          InkWell(
                            onTap: () async {
                              final date = await showDatePicker(context: context, initialDate: selectedDate!, firstDate: DateTime(2020), lastDate: DateTime.now());
                              if (date != null) setStateDialog(() => selectedDate = date);
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(labelText: 'Data Acquisizione *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.calendar_today)),
                              child: Text(DateFormat('dd/MM/yyyy').format(selectedDate!)),
                            ),
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<String>(
                            isExpanded: true,
                            value: selectedActivityType,
                            decoration: const InputDecoration(labelText: 'Tipo di Attività *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)),
                            items: activityOptions.map((opt) => DropdownMenuItem(value: opt, child: Text(opt, overflow: TextOverflow.ellipsis))).toList(),
                            onChanged: (v) => setStateDialog(() => selectedActivityType = v!),
                          ),
                          const SizedBox(height: 16),
                          if (selectedActivityType == 'Altro') ...[
                            TextField(controller: altroCtrl, decoration: const InputDecoration(labelText: 'Specifica tipo *', border: OutlineInputBorder())),
                            const SizedBox(height: 16),
                          ],
                          TextField(controller: luogoCtrl, decoration: const InputDecoration(labelText: 'Luogo / Struttura *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.location_on))),
                          const SizedBox(height: 16),

                          FutureBuilder<QuerySnapshot>(
                            future: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Tutor Aziendale').get(),
                            builder: (context, snapshot) {
                              List<DropdownMenuItem<String?>> items = [const DropdownMenuItem<String?>(value: null, child: Text("Nessun Tutor (Invia diretto al Docente)", style: TextStyle(color: Colors.grey)))];
                              if (snapshot.hasData) {
                                items.addAll(snapshot.data!.docs.map((doc) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  String label = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                                  return DropdownMenuItem<String?>(value: doc.id, child: Text("Tutor: ${label.isEmpty ? data['email'] : label}", overflow: TextOverflow.ellipsis));
                                }).toList());
                              }
                              return DropdownButtonFormField<String?>(
                                isExpanded: true,
                                value: selectedTutorId,
                                decoration: const InputDecoration(labelText: 'Tutor Aziendale (Opzionale)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.business_center)),
                                items: items,
                                onChanged: (v) => setStateDialog(() => selectedTutorId = v),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          FutureBuilder<QuerySnapshot>(
                            future: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Docente').get(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) return const LinearProgressIndicator();
                              return DropdownButtonFormField<String>(
                                isExpanded: true,
                                value: selectedDocenteId,
                                decoration: const InputDecoration(labelText: 'Docente Responsabile *', border: OutlineInputBorder(), prefixIcon: Icon(Icons.school)),
                                items: snapshot.data!.docs.map((doc) {
                                  final data = doc.data() as Map<String, dynamic>;
                                  String label = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                                  return DropdownMenuItem(value: doc.id, child: Text("Prof. ${label.isEmpty ? data['email'] : label}", overflow: TextOverflow.ellipsis));
                                }).toList(),
                                onChanged: (v) => setStateDialog(() => selectedDocenteId = v),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla', style: TextStyle(color: Colors.grey))),
                    ElevatedButton(
                      onPressed: () => _inviaRichiesta(compId, compDesc, selectedDate!, luogoCtrl.text, selectedTutorId, selectedDocenteId, selectedActivityType, altroCtrl.text, ctx),
                      style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
                      child: const Text('Invia Richiesta'),
                    )
                  ],
                );
              }
          );
        }
    );
  }

  Future<void> _inviaRichiesta(String compId, String compDesc, DateTime data, String luogo, String? tutorId, String? docenteId, String tipoAttivita, String tipoAltro, BuildContext dialogCtx) async {
    if (luogo.isEmpty || docenteId == null || (tipoAttivita == 'Altro' && tipoAltro.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Compila tutti i campi obbligatori!'), backgroundColor: Colors.red));
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      bool hasTutor = tutorId != null && tutorId.isNotEmpty;
      await FirebaseFirestore.instance.collection('competency_logbooks').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'studentName': user.email?.split('@')[0] ?? 'Studente',
        'competencyId': compId,
        'competencyName': compDesc,
        'status': hasTutor ? 'PENDING_TUTOR' : 'TUTOR_APPROVED',
        'dati_acquisizione': {
          'data': Timestamp.fromDate(data),
          'luogo': luogo,
          'tipoAttivita': tipoAttivita == 'Altro' ? tipoAltro : tipoAttivita,
          'tutorId': tutorId,
          'docenteId': docenteId,
        },
        'timestamp': FieldValue.serverTimestamp(),
      });
      if (hasTutor) {
        await FirebaseFirestore.instance.collection('notifiche').add({'userId': tutorId, 'title': 'Nuova competenza', 'body': 'Richiesta firma per $compId', 'timestamp': FieldValue.serverTimestamp(), 'letta': false});
      } else {
        await FirebaseFirestore.instance.collection('notifiche').add({'userId': docenteId, 'title': 'Competenza (No Tutor)', 'body': 'Approvazione diretta per $compId', 'timestamp': FieldValue.serverTimestamp(), 'letta': false});
      }
      if (mounted) {
        Navigator.pop(dialogCtx);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Richiesta inviata!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text('Logbook Competenze (38)'), backgroundColor: primaryGreen, foregroundColor: Colors.white),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            children: [
              _buildSearchBar(),
              Expanded(child: _buildCompetenciesList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search, color: Colors.grey), hintText: "Cerca...", border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none), filled: true, fillColor: Colors.grey.shade100),
          ),
        ],
      ),
    );
  }

  Widget _buildCompetenciesList() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();
    if (_isLoadingCompetenze) return Center(child: CircularProgressIndicator(color: primaryGreen));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('competency_logbooks').where('studentId', isEqualTo: user.uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator(color: primaryGreen));

        Map<String, String> statusMap = {};
        Map<String, String> feedbackMap = {};
        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            var data = doc.data() as Map<String, dynamic>;
            String cId = data['competencyId'] ?? '';
            String currentStatus = data['status'] ?? 'Non Acquisita';

            // LOGICA INTELLIGENTE: Il Docente Approved vince sempre su tutto
            if (statusMap[cId] == 'DOCENTE_APPROVED') continue;
            statusMap[cId] = currentStatus;

            if (data.containsKey('feedbackNotes')) feedbackMap[cId] = data['feedbackNotes'];
          }
        }

        final filteredList = _competenze.where((comp) {
          final bool matchText = comp['descrizione']!.toLowerCase().contains(_searchQuery) || comp['id']!.contains(_searchQuery);
          String currentStatus = statusMap[comp['id']] ?? 'Non Acquisita';
          String filterStatus = currentStatus;
          if (currentStatus == 'PENDING_TUTOR' || currentStatus == 'TUTOR_APPROVED') filterStatus = 'In Attesa';
          if (currentStatus == 'DOCENTE_APPROVED') filterStatus = 'Approvato';
          final bool matchStatus = _statusFilter == 'Tutte' || filterStatus == _statusFilter;
          return matchText && matchStatus;
        }).toList();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filteredList.length,
          itemBuilder: (context, index) {
            final comp = filteredList[index];
            final status = statusMap[comp['id']] ?? 'Non Acquisita';
            final feedback = feedbackMap[comp['id']];
            return _buildCompetencyCard(comp, status, feedback);
          },
        );
      },
    );
  }

  Widget _buildCompetencyCard(Map<String, String> comp, String status, String? feedback) {
    Color statusColor = Colors.grey;
    IconData statusIcon = Icons.radio_button_unchecked;
    if (status == 'PENDING_TUTOR') { statusColor = Colors.orange; statusIcon = Icons.hourglass_empty; }
    else if (status == 'TUTOR_APPROVED') { statusColor = Colors.blue; statusIcon = Icons.hourglass_bottom; }
    else if (status == 'Approvato' || status == 'DOCENTE_APPROVED') { statusColor = Colors.green; statusIcon = Icons.check_circle; }
    else if (status == 'Da Revisionare') { statusColor = Colors.red; statusIcon = Icons.error_outline; }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Text("Competenza ${comp['id']}", style: const TextStyle(fontWeight: FontWeight.bold)), const Spacer(), Icon(statusIcon, color: statusColor)]),
            const SizedBox(height: 16),
            Text(comp['descrizione'] ?? '', style: const TextStyle(fontSize: 15, height: 1.4)),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: (status == 'Approvato' || status == 'DOCENTE_APPROVED')
                  ? Text("Competenza Acquisita", style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold))
                  : ElevatedButton.icon(
                onPressed: () => _apriDialogRichiesta(comp['id'] ?? '', comp['descrizione'] ?? ''),
                icon: const Icon(Icons.edit_document, size: 18),
                label: Text(status == 'Da Revisionare' ? 'NUOVA RICHIESTA' : 'INSERISCI E RICHIEDI FIRMA'),
                style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
              ),
            )
          ],
        ),
      ),
    );
  }
}