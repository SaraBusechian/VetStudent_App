import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// --- Import delle pagine di destinazione ---
import 'resources_pages.dart';
import 'tesi_list_page.dart';
import 'qr_scanner_page.dart';
import 'student_quiz_results_page.dart';
import 'profile_page.dart'; // IMPORT AGGIUNTO

class StudentHomePage extends StatelessWidget {
  final Function(int)? onNavigate;

  const StudentHomePage({super.key, this.onNavigate});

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
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final String userEmail = user?.email ?? '';
    final String name = userEmail.split('@').first;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Benvenuto, $name!', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
          const SizedBox(height: 8),
          const Text('La tua scrivania virtuale per le attività cliniche.', style: TextStyle(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 32),

          const Text('Strumenti Rapidi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
          const SizedBox(height: 16),

          LayoutBuilder(
              builder: (context, constraints) {
                int crossAxisCount = constraints.maxWidth > 800 ? 4 : (constraints.maxWidth > 600 ? 3 : 2);
                return GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.2,
                  children: [
                    _buildQuickTool(context, 'Scanner QR & Presenze', Icons.qr_code_scanner, Colors.blueGrey, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const QrScannerPage(mode: QrScannerMode.presenze)));
                    }),
                    _buildQuickTool(context, 'Risorse e Libreria', Icons.library_books, Colors.orange, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ResourcesPage()));
                    }),
                    _buildQuickTool(context, 'Bacheca Tesi', FontAwesomeIcons.graduationCap, Colors.teal, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const TesiListPage()));
                    }),
                    _buildQuickTool(context, 'Storico Quiz', FontAwesomeIcons.medal, Colors.purple, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentQuizResultsPage()));
                    }),
                    // BOTTONE PROFILO SICURO
                    _buildQuickTool(context, 'Mio Profilo', Icons.person, Colors.indigo, () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfilePage(isStandalone: true)));
                    }),
                  ],
                );
              }
          ),
        ],
      ),
    );
  }
}