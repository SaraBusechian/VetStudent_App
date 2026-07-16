import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'case_detail_page.dart';

class ReviewLogbookWeb extends StatefulWidget {
  const ReviewLogbookWeb({super.key});

  @override
  State<ReviewLogbookWeb> createState() => _ReviewLogbookWebState();
}

class _ReviewLogbookWebState extends State<ReviewLogbookWeb> {
  final Color primaryGreen = const Color(0xFF008240);
  String _userRole = '';
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    if (currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists) {
        setState(() {
          _userRole = doc.data()?['role'] ?? '';
        });
      }
    } catch (e) {
      debugPrint("Errore fetch role: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_userRole.isEmpty) {
      return Center(child: CircularProgressIndicator(color: primaryGreen));
    }

    // Se è un Tutor, nascondiamo la Tab dei Caselog (che competono solo al Docente)
    bool isTutor = _userRole == 'Tutor Aziendale';

    return DefaultTabController(
      length: isTutor ? 1 : 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Text('Firme e Convalide', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGreen)),
          const SizedBox(height: 8),
          Text(isTutor ? 'Valida le competenze degli studenti eseguite presso la tua struttura.' : 'Valida i casi clinici e le competenze del logbook degli studenti.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
          const SizedBox(height: 24),

          // TAB BAR
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
            child: TabBar(
              labelColor: primaryGreen,
              unselectedLabelColor: Colors.grey,
              indicatorColor: primaryGreen,
              indicatorWeight: 3,
              tabs: [
                if (!isTutor) const Tab(icon: Icon(FontAwesomeIcons.stethoscope, size: 18), text: "Casi Clinici (Caselog)"),
                const Tab(icon: Icon(FontAwesomeIcons.bookMedical, size: 18), text: "Competenze (Logbook)"),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // CONTENUTO DELLE TAB
          Expanded(
            child: TabBarView(
              children: [
                if (!isTutor) _buildCaselogList(context, primaryGreen),
                _buildCompetencyList(context, primaryGreen),
              ],
            ),
          )
        ],
      ),
    );
  }

  // ===========================================================================
  // TAB 1: LISTA CASI CLINICI (Caselog) - Solo Docenti
  // ===========================================================================
  Widget _buildCaselogList(BuildContext context, Color color) {
    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('caselogs').where('status', isEqualTo: 'Inviato').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Errore: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator(color: color));
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return _buildEmptyState(FontAwesomeIcons.fileMedical, "Nessun caso clinico in attesa di revisione.");

          return ListView.builder(
              padding: const EdgeInsets.only(top: 8),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;
                String dateStr = data['date'] ?? 'N/D';

                return Card(
                  elevation: 1, margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(FontAwesomeIcons.stethoscope, color: color, size: 20)),
                    title: Text(data['procedureName'] ?? data['motivoVisita'] ?? 'Caso Clinico', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Text("Studente: ${data['studentName'] ?? data['studentEmail']}\nData Inserimento: $dateStr")),
                    isThreeLine: true,
                    trailing: ElevatedButton.icon(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CaseDetailWeb(caseData: data, caseRef: doc.reference))),
                      icon: const Icon(Icons.remove_red_eye, size: 18),
                      label: const Text("Revisiona"),
                      style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                    ),
                  ),
                );
              }
          );
        }
    );
  }

  // ===========================================================================
  // TAB 2: LISTA COMPETENZE (Logbook) - Filtrata in base allo Stato e al Ruolo
  // ===========================================================================
  Widget _buildCompetencyList(BuildContext context, Color color) {
    if (currentUser == null) return const SizedBox();

    // MACCHINA A STATI:
    // Se sono Tutor, voglio vedere quelle 'PENDING_TUTOR' a me assegnate
    // Se sono Docente, voglio vedere quelle 'TUTOR_APPROVED' a me assegnate
    String statusToWatch = _userRole == 'Tutor Aziendale' ? 'PENDING_TUTOR' : 'TUTOR_APPROVED';
    String fieldToWatch = _userRole == 'Tutor Aziendale' ? 'dati_acquisizione.tutorId' : 'dati_acquisizione.docenteId';

    return StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('competency_logbooks')
            .where('status', isEqualTo: statusToWatch)
            .where(fieldToWatch, isEqualTo: currentUser!.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Errore: ${snapshot.error}", style: const TextStyle(color: Colors.red)));
          if (snapshot.connectionState == ConnectionState.waiting) return Center(child: CircularProgressIndicator(color: color));

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState(FontAwesomeIcons.checkDouble, "Nessuna competenza in attesa di tua firma.");
          }

          return ListView.builder(
              padding: const EdgeInsets.only(top: 8),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;
                final datiAcq = data['dati_acquisizione'] as Map<String, dynamic>? ?? {};

                String dateStr = '-';
                if (datiAcq['data'] != null) {
                  dateStr = DateFormat('dd/MM/yyyy').format((datiAcq['data'] as Timestamp).toDate());
                }
                String luogo = datiAcq['luogo'] ?? 'Non specificato';

                return Card(
                  elevation: 1, margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: CircleAvatar(backgroundColor: Colors.orange.withOpacity(0.1), child: const Icon(FontAwesomeIcons.signature, color: Colors.orange, size: 20)),
                    title: Text(data['competencyName'] ?? 'Competenza', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Studente: ${data['studentName'] ?? data['studentEmail']}", style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                          const SizedBox(height: 4),
                          Text("Data: $dateStr | Luogo: $luogo", style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _showRejectDialog(context, doc.reference, data['studentId']),
                          icon: const Icon(Icons.close, color: Colors.red, size: 18),
                          label: const Text("Rifiuta"),
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () => _approvaCompetenza(context, doc.reference, data),
                          icon: const Icon(Icons.check, color: Colors.white, size: 18),
                          label: const Text("Firma", style: TextStyle(fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white),
                        ),
                      ],
                    ),
                  ),
                );
              }
          );
        }
    );
  }

  // --- LOGICA DI APPROVAZIONE ---
  Future<void> _approvaCompetenza(BuildContext context, DocumentReference ref, Map<String, dynamic> data) async {
    try {
      if (_userRole == 'Tutor Aziendale') {
        // Il Tutor ha firmato: passiamo la palla al Docente
        await ref.update({
          'status': 'TUTOR_APPROVED',
          'timestamp_tutor': FieldValue.serverTimestamp(),
        });

        // Genera notifica per il docente responsabile
        String? docenteId = data['dati_acquisizione']?['docenteId'];
        if (docenteId != null) {
          await FirebaseFirestore.instance.collection('notifiche').add({
            'userId': docenteId,
            'title': 'Competenza pre-validata dal Tutor',
            'body': 'Lo studente ${data['studentName']} ha una competenza pronta per l\'approvazione finale.',
            'timestamp': FieldValue.serverTimestamp(),
            'letta': false,
          });
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hai pre-validato la competenza. Inviata al Docente per approvazione finale.'), backgroundColor: Colors.blue));
      } else {
        // Il Docente ha firmato: Pratica chiusa!
        await ref.update({
          'status': 'DOCENTE_APPROVED', // Oppure 'Approvato'
          'timestamp_docente': FieldValue.serverTimestamp(),
        });

        // Notifica allo studente
        await FirebaseFirestore.instance.collection('notifiche').add({
          'userId': data['studentId'],
          'title': 'Competenza Approvata!',
          'body': 'Il tuo logbook è stato aggiornato: competenza "${data['competencyId']}" acquisita.',
          'timestamp': FieldValue.serverTimestamp(),
          'letta': false,
        });
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Competenza firmata definitivamente!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    }
  }

  // --- LOGICA DI RIFIUTO ---
  void _showRejectDialog(BuildContext context, DocumentReference ref, String studentId) {
    final noteCtrl = TextEditingController();
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Rifiuta Competenza"),
          content: TextField(
            controller: noteCtrl,
            decoration: const InputDecoration(labelText: "Motivo del rifiuto (Feedback per lo studente)", border: OutlineInputBorder()),
            maxLines: 3,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Annulla")),
            ElevatedButton(
              onPressed: () async {
                await ref.update({
                  'status': 'Da Revisionare',
                  'feedbackNotes': noteCtrl.text.trim(),
                });
                // Notifica allo studente
                await FirebaseFirestore.instance.collection('notifiche').add({
                  'userId': studentId,
                  'title': 'Competenza Rifiutata',
                  'body': 'Una competenza è stata rimandata indietro con feedback.',
                  'timestamp': FieldValue.serverTimestamp(),
                  'letta': false,
                });
                if (mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Competenza rimandata allo studente.'), backgroundColor: Colors.orange));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: const Text("Conferma Rifiuto"),
            )
          ],
        )
    );
  }

  Widget _buildEmptyState(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey.shade500, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("Quando arriveranno richieste di tua competenza, appariranno qui.", style: TextStyle(color: Colors.grey.shade400, fontSize: 14)),
        ],
      ),
    );
  }
}