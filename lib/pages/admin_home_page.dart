import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'calculators_list_page.dart';
import 'notepad_page.dart';
import 'profile_page.dart'; // IMPORT AGGIUNTO

class AdminHomePage extends StatelessWidget {
  final String userRole;
  final Function(int)? onNavigate; // <-- Aggiunto per evitare l'errore!

  const AdminHomePage({super.key, required this.userRole, this.onNavigate});

  Widget _buildStatCard(BuildContext context, String title, Color color, IconData icon, String collection, int targetIndex) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection(collection).snapshots(),
      builder: (context, snapshot) {
        int count = snapshot.hasData ? snapshot.data!.docs.length : 0;
        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: InkWell(
            onTap: () {
              if (onNavigate != null && targetIndex != -1) {
                onNavigate!(targetIndex);
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(count.toString(), style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
                        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickTool(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: color),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Benvenuto nel Portale!', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
          const SizedBox(height: 8),
          const Text('Monitora e gestisci le attività degli studenti in tempo reale.', style: TextStyle(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 32),

          const Text('Strumenti Rapidi e Attività', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20))),
          const SizedBox(height: 16),
          LayoutBuilder(
              builder: (context, constraints) {
                int cols = constraints.maxWidth > 1000 ? 4 : (constraints.maxWidth > 600 ? 2 : 1);

                int indexTesi = userRole == 'Docente' ? 3 : -1;
                int indexUscite = userRole == 'Docente' ? 4 : 3;
                int indexQuiz = userRole == 'Docente' ? 6 : -1;

                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: cols,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 2.0,
                  children: [
                    _buildQuickTool(context, 'Calcolatori Clinici', FontAwesomeIcons.calculator, Colors.blue.shade700, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorsListPage()))),
                    _buildQuickTool(context, 'Note Personali', FontAwesomeIcons.penNib, Colors.amber.shade700, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotepadPage()))),
                    // BOTTONE PROFILO DOCENTE
                    _buildQuickTool(context, 'Mio Profilo', Icons.person, Colors.indigo, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage(isStandalone: true)))),

                    if (userRole == 'Docente') ...[
                      _buildStatCard(context, 'Tesi Proposte', Colors.teal, Icons.school, 'public_tesi', indexTesi),
                      _buildStatCard(context, 'Quiz Interattivi', Colors.purple, Icons.quiz, 'quizzes', indexQuiz),
                    ],
                    _buildStatCard(context, 'Uscite e Tirocini', Colors.orange, Icons.calendar_month, 'public_uscite', indexUscite),
                  ],
                );
              }
          ),
        ],
      ),
    );
  }
}