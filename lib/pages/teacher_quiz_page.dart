import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';

class TeacherQuizPage extends StatefulWidget {
  final String? quizId; // Permettiamo di passare un quizId dinamico

  const TeacherQuizPage({super.key, this.quizId});

  @override
  State<TeacherQuizPage> createState() => _TeacherQuizPageState();
}

class _TeacherQuizPageState extends State<TeacherQuizPage> {
  late String _quizId;
  bool _isLoading = false;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    // Usa il quizId passato o un default
    _quizId = widget.quizId ?? 'default_quiz';
  }

  // Questa funzione inietta un quiz di prova nel database!
  Future<void> _createDummyQuiz() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('quizzes').doc(_quizId).set({
        'title': 'Quiz di Prova - Fisiologia Clinica',
        'isActive': true,
        'questions': [
          {
            'question': 'Qual è la frequenza cardiaca normale di un cane adulto di taglia media a riposo?',
            'options': ['30-40 bpm', '70-120 bpm', '150-200 bpm', '20-50 bpm'],
            'correctIndex': 1,
          },
          {
            'question': 'Quale di questi NON è un segno clinico di disidratazione grave (10-12%)?',
            'options': ['TRC > 3 sec', 'Plica cutanea persistente', 'Poliuria', 'Occhi infossati'],
            'correctIndex': 2,
          }
        ]
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Quiz creato e attivato!'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleQuizState(bool currentState) async {
    try {
      await FirebaseFirestore.instance.collection('quizzes').doc(_quizId).update({
        'isActive': !currentState
      });
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Nota: questo widget non ha lo Scaffold/AppBar apposta, perché lo inseriamo dentro la Dashboard principale!
    return StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('quizzes').doc(_quizId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: primaryGreen));
          }

          // Se il quiz non esiste nel database, mostriamo il tasto per generarlo
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.quiz, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Nessun quiz di prova presente nel database.', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _createDummyQuiz,
                    icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white)) : const Icon(Icons.add),
                    label: Text(_isLoading ? 'CREAZIONE IN CORSO...' : 'CREA QUIZ DI PROVA'),
                    style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)),
                  )
                ],
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final bool isActive = data['isActive'] ?? false;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.podcasts, size: 60, color: primaryGreen),
                    const SizedBox(height: 16),
                    Text(data['title'] ?? 'Quiz', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const Text('Pannello di controllo del Docente', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 32),

                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          children: [
                            Text('Stato Attuale:', style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
                            const SizedBox(height: 8),
                            Text(
                                isActive ? 'ATTIVO (Gli studenti possono giocare)' : 'CHIUSO',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isActive ? Colors.green : Colors.red)
                            ),
                            const SizedBox(height: 24),
                            SwitchListTile(
                              title: const Text('Attiva/Disattiva Accessi', style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: const Text('Sblocca il quiz sui dispositivi degli studenti.'),
                              value: isActive,
                              activeColor: Colors.green,
                              onChanged: (val) => _toggleQuizState(!val),
                            )
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),
                    if (isActive) ...[
                      const Text('Mostra questo codice sulla LIM:', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.green.shade200, width: 3),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.2), blurRadius: 20)]
                        ),
                        child: QrImageView(
                          data: 'QUIZ_$_quizId', // Questo è il codice che lo scanner studente si aspetta!
                          version: QrVersions.auto,
                          size: 200.0,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text('Gli studenti devono usare la funzione "Scanner" dall\'app per partecipare.', style: TextStyle(fontSize: 13, color: Colors.grey)),
                    ]
                  ],
                ),
              ),
            ),
          );
        }
    );
  }
}