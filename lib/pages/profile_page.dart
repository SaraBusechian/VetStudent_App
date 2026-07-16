import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'login_page.dart';
import 'qr_scanner_page.dart';
import 'generate_qr_page.dart';
import 'add_tesi_page.dart';
import 'tesi_list_page.dart';
import 'review_logbook_page.dart';
import 'add_uscite_page.dart';
import 'notepad_page.dart';
import 'osce_page.dart';
import 'my_library_page.dart';
import 'notification_settings_page.dart';
import 'calculators_list_page.dart';
import 'student_caselog_page.dart';
import 'student_osce_results_page.dart';
import 'upload_diagramma_page.dart';
import 'book_appointment_page.dart';
import 'teacher_appointments_page.dart';
import 'teachers_directory_page.dart';
import 'students_directory_page.dart';

class ProfilePage extends StatefulWidget {
  final bool isStandalone; // Novità: capiamo se siamo dentro la dashboard o no
  const ProfilePage({super.key, this.isStandalone = true});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _role = 'Studente';
  int _annoDiCorso = 1;
  bool _isLoading = true;

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    if (currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        setState(() {
          _role = data['role'] ?? 'Studente';
          if (data.containsKey('annoDiCorso')) {
            var annoRaw = data['annoDiCorso'];
            if (annoRaw is int) {
              _annoDiCorso = annoRaw;
            } else if (annoRaw is String) {
              _annoDiCorso = int.tryParse(annoRaw) ?? 1;
            }
          }
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildFeatureButton({required BuildContext context, required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Card(
        elevation: 1.0,
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 12.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
        child: ListTile(
          leading: FaIcon(icon, color: primaryGreen, size: 24),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
          subtitle: Text(subtitle, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
          trailing: Icon(Icons.arrow_forward_ios, color: primaryGreen, size: 14),
          onTap: onTap,
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) return const WebLoginPage();

    bool isDocente = _role == 'Docente' || _role == 'Admin';
    bool isTutor = _role == 'Tutor Aziendale';
    bool isStudent = _role == 'Studente' || _role == 'Erasmus';
    bool isAlumnus = _role == 'Laureato' || _role == 'Alumnus Erasmus';

    Widget bodyContent = _isLoading
        ? Center(child: CircularProgressIndicator(color: primaryGreen))
        : Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // INFO UTENTE
              Center(
                child: Column(
                  children: [
                    CircleAvatar(
                        radius: 40,
                        backgroundColor: primaryGreen.withOpacity(0.1),
                        child: Text(_role[0].toUpperCase(), style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGreen))
                    ),
                    const SizedBox(height: 16),
                    Text(currentUser!.email ?? 'Utente', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Chip(
                      label: Text(isStudent ? '$_role - Anno $_annoDiCorso' : _role, style: const TextStyle(color: Colors.white)),
                      backgroundColor: primaryGreen,
                      side: BorderSide.none,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              const Text("Risorse Personali", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
              const SizedBox(height: 16),

              _buildFeatureButton(
                context: context, icon: FontAwesomeIcons.noteSticky, title: 'Blocco Note', subtitle: 'I tuoi appunti personali',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotepadPage())),
              ),
              _buildFeatureButton(
                context: context, icon: FontAwesomeIcons.bookBookmark, title: 'La Mia Biblioteca', subtitle: 'Articoli e link salvati',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyLibraryPage())),
              ),
              _buildFeatureButton(
                context: context, icon: FontAwesomeIcons.calculator, title: 'Calcolatori Clinici', subtitle: 'Dosaggi, Fluidi, Conversioni',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorsListPage())),
              ),
              _buildFeatureButton(
                context: context, icon: Icons.notifications, title: 'Impostazioni Notifiche', subtitle: 'Scegli cosa ricevere',
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsPage())),
              ),

              if (isStudent && _annoDiCorso >= 3)
                _buildFeatureButton(
                  context: context, icon: Icons.assignment_turned_in, title: 'Risultati OSCE', subtitle: 'Vedi le tue valutazioni pratiche',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentOsceResultsPage())),
                ),

              if (isStudent)
                _buildFeatureButton(
                  context: context, icon: FontAwesomeIcons.diagramProject, title: 'Invia Schema / Mappa', subtitle: 'Carica foto per revisione',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadDiagrammaPage())),
                ),

              if (isStudent)
                _buildFeatureButton(
                  context: context, icon: FontAwesomeIcons.calendarCheck, title: 'Prenota Ricevimento', subtitle: 'Colloquio o revisione tesi',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BookAppointmentPage())),
                ),

              if (isStudent || isAlumnus)
                _buildFeatureButton(
                  context: context, icon: FontAwesomeIcons.addressBook, title: 'Rubrica Docenti', subtitle: 'Contatta via Email',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TeachersDirectoryPage())),
                ),
            ],
          ),
        ),
      ),
    );

    // Se la pagina è aperta a sé stante, mostra l'AppBar (es. su Mobile senza navbar)
    // Se è dentro la Dashboard Web, ometti l'AppBar per evitare doppioni
    return widget.isStandalone
        ? Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text('Il Mio Profilo'), backgroundColor: primaryGreen, foregroundColor: Colors.white),
      body: bodyContent,
    )
        : Scaffold(backgroundColor: const Color(0xFFF8FAFC), body: bodyContent);
  }
}