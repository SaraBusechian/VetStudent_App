import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// --- IMPORT DELLE PAGINE ---
import 'pages/generate_qr_page.dart';
import 'pages/review_logbook_page.dart';
import 'pages/student_caselog_page.dart';
import 'pages/student_logbook_page.dart';
import 'pages/tirocinio_diary_page.dart';
import 'pages/login_page.dart';
import 'pages/resources_pages.dart';
import 'pages/simulation_list_page.dart';
import 'pages/tesi_list_page.dart';
import 'pages/uscite_list_page.dart';
import 'pages/manage_quiz_page.dart';
import 'pages/profile_page.dart';
import 'pages/admin_home_page.dart';
import 'pages/student_home_page.dart';
import 'pages/qr_scanner_page.dart';
import 'pages/student_quiz_results_page.dart';
import 'pages/manage_users_page.dart';   // Aggiunto per l'Admin
import 'pages/all_attendance_page.dart'; // Aggiunto per Admin/Docente

// Classe helper per definire le voci di menu in modo pulito
class MenuItem {
  final String label;
  final IconData icon;
  final Widget page;

  MenuItem(this.label, this.icon, this.page);
}

// ==============================================================================
// 1. DASHBOARD AMMINISTRATIVA / DOCENTE (Responsive)
// ==============================================================================
class AdminDashboard extends StatefulWidget {
  final String userRole;
  const AdminDashboard({super.key, required this.userRole});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  final Color primaryGreen = const Color(0xFF1B5E20);

  void _navigateToIndex(int index) {
    setState(() { _selectedIndex = index; });
  }

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // Costruisce la lista di pagine a seconda dei permessi
  List<MenuItem> _getMenuItems() {
    List<MenuItem> items = [];

    if (widget.userRole == 'Admin') {
      items.add(MenuItem('Dashboard Admin', Icons.dashboard, AdminHomePage(userRole: 'Admin', onNavigate: _navigateToIndex)));
      items.add(MenuItem('Gestione Utenti', Icons.manage_accounts, const ManageUsersWeb()));
      items.add(MenuItem('Registro Presenze', Icons.checklist_rtl, const AllAttendanceWeb()));
      items.add(MenuItem('Mio Profilo', Icons.person, const ProfilePage(isStandalone: false)));
    } else {
      items.add(MenuItem('Dashboard', Icons.dashboard, AdminHomePage(userRole: widget.userRole, onNavigate: _navigateToIndex)));
      items.add(MenuItem('Firme e Convalide', Icons.fact_check, const ReviewLogbookWeb()));
      items.add(MenuItem('Registro Presenze', Icons.playlist_add_check, const AllAttendanceWeb()));
      items.add(MenuItem('Genera QR Lezione', Icons.qr_code_2, const GenerateQrPage()));

      if (widget.userRole == 'Docente') {
        items.add(MenuItem('Gestione Tesi', Icons.school, const TesiListPage()));
      }

      items.add(MenuItem('Uscite & Attività', Icons.calendar_month, const UsciteListPage()));

      if (widget.userRole == 'Docente') {
        items.add(MenuItem('Risorse Didattiche', Icons.library_books, const ResourcesPage()));
        items.add(MenuItem('Gestione Quiz', Icons.quiz, const ManageQuizWeb()));
      }

      items.add(MenuItem('Mio Profilo', Icons.person, const ProfilePage(isStandalone: false)));
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    // Sotto gli 800px si passa forzatamente al menu a scomparsa (Mobile)
    final bool isDesktop = MediaQuery.of(context).size.width >= 800;
    final List<MenuItem> menuItems = _getMenuItems();
    final Color bgColor = widget.userRole == 'Admin' ? Colors.blueGrey.shade900 : primaryGreen;
    final String userEmail = FirebaseAuth.instance.currentUser?.email ?? 'utente@uniroma2.it';

    if (isDesktop) {
      // --- LAYOUT DESKTOP/WEB (Sidebar fissa) ---
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _navigateToIndex,
              backgroundColor: bgColor,
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedIconTheme: const IconThemeData(color: Colors.white60),
              selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              unselectedLabelTextStyle: const TextStyle(color: Colors.white60),
              extended: true,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: Column(
                  children: [
                    Icon(
                        widget.userRole == 'Admin' ? FontAwesomeIcons.shieldHalved :
                        (widget.userRole == 'Tutor Aziendale' ? FontAwesomeIcons.userMd : FontAwesomeIcons.userTie),
                        color: Colors.white,
                        size: 40
                    ),
                    const SizedBox(height: 8),
                    Text(widget.userRole, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              destinations: menuItems.map((item) => NavigationRailDestination(
                icon: Icon(item.icon),
                label: Text(item.label),
              )).toList(),
              trailing: Expanded(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: IconButton(
                      icon: const Icon(Icons.logout, color: Colors.redAccent),
                      onPressed: () => _logout(context),
                      tooltip: 'Esci',
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Container(
                color: Colors.grey.shade100,
                child: menuItems[_selectedIndex].page,
              ),
            ),
          ],
        ),
      );
    } else {
      // --- LAYOUT MOBILE (Drawer a scomparsa) ---
      return Scaffold(
        appBar: AppBar(
          title: Text(menuItems[_selectedIndex].label),
          backgroundColor: bgColor,
          foregroundColor: Colors.white, // Forza il pulsante "hamburger" bianco
        ),
        drawer: Drawer(
          backgroundColor: bgColor, // Fondo verde scuro garantito
          child: SafeArea(
            child: Column(
              children: [
                // Header Utente
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.person, size: 35, color: bgColor),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.userRole, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(userEmail, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white30),
                // Voci Menu (Forzatamente Bianche)
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: menuItems.length,
                    itemBuilder: (context, index) {
                      final item = menuItems[index];
                      final isSelected = _selectedIndex == index;
                      return ListTile(
                        leading: Icon(item.icon, color: Colors.white),
                        title: Text(item.label, style: TextStyle(color: Colors.white, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                        selected: isSelected,
                        selectedTileColor: Colors.white.withOpacity(0.2), // Evidenziatore più marcato
                        onTap: () {
                          _navigateToIndex(index);
                          Navigator.pop(context); // Chiude il drawer al click
                        },
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white30),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text('Esci', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  onTap: () => _logout(context),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        body: Container(
          color: Colors.grey.shade100,
          child: menuItems[_selectedIndex].page,
        ),
      );
    }
  }
}

// ==============================================================================
// 2. DASHBOARD STUDENTE (Responsive)
// ==============================================================================
class StudentDashboard extends StatefulWidget {
  final String userRole;
  final int annoDiCorso;

  const StudentDashboard({super.key, required this.userRole, required this.annoDiCorso});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _selectedIndex = 0;
  final Color primaryGreen = const Color(0xFF2E7D32);

  void _navigateToIndex(int index) {
    setState(() { _selectedIndex = index; });
  }

  void _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  List<MenuItem> _getMenuItems() {
    List<MenuItem> items = [
      MenuItem('Home', Icons.dashboard, StudentHomePage(onNavigate: _navigateToIndex)),
      MenuItem('Scanner QR', Icons.qr_code_scanner, const QrScannerPage(mode: QrScannerMode.presenze)),
      MenuItem('Casi Clinici (Caselog)', FontAwesomeIcons.stethoscope, StudentCaselogWeb(annoDiCorso: widget.annoDiCorso)),
      MenuItem('Logbook Competenze', Icons.menu_book, const StudentLogbookWeb()),
      MenuItem('Diario Tirocinio', FontAwesomeIcons.bookOpenReader, const TirocinioDiaryPage()),
      MenuItem('Bacheca Tesi', FontAwesomeIcons.graduationCap, const TesiListPage()),
      MenuItem('Risorse & Biblioteca', Icons.library_books, const ResourcesPage()),
      MenuItem('Uscite & Attività', Icons.calendar_month, const UsciteListPage()),
      MenuItem('Simulazioni', Icons.gamepad, const SimulationListPage()),
      MenuItem('Storico Quiz', FontAwesomeIcons.medal, const StudentQuizResultsPage()),
      MenuItem('Mio Profilo', Icons.person, const ProfilePage(isStandalone: false)),
    ];
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktop = MediaQuery.of(context).size.width >= 800;
    final List<MenuItem> menuItems = _getMenuItems();
    final String userEmail = FirebaseAuth.instance.currentUser?.email ?? 'studente@uniroma2.it';

    if (isDesktop) {
      // --- LAYOUT DESKTOP/WEB ---
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _navigateToIndex,
              backgroundColor: primaryGreen,
              selectedIconTheme: const IconThemeData(color: Colors.white),
              unselectedIconTheme: const IconThemeData(color: Colors.white60),
              selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              unselectedLabelTextStyle: const TextStyle(color: Colors.white60),
              extended: true,
              leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24.0),
                  child: Column(
                      children: [
                        const Icon(FontAwesomeIcons.userGraduate, color: Colors.white, size: 40),
                        const SizedBox(height: 8),
                        Text('${widget.userRole} - Anno ${widget.annoDiCorso}', style: const TextStyle(color: Colors.white70, fontSize: 12))
                      ]
                  )
              ),
              destinations: menuItems.map((item) => NavigationRailDestination(
                icon: Icon(item.icon),
                label: Text(item.label),
              )).toList(),
              trailing: Expanded(
                  child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                          padding: const EdgeInsets.only(bottom: 24.0),
                          child: IconButton(
                            icon: const Icon(Icons.logout, color: Colors.redAccent),
                            onPressed: () => _logout(context),
                            tooltip: 'Esci',
                          )
                      )
                  )
              ),
            ),
            Expanded(
              child: Container(
                color: Colors.white,
                child: menuItems[_selectedIndex].page,
              ),
            ),
          ],
        ),
      );
    } else {
      // --- LAYOUT MOBILE ---
      return Scaffold(
        appBar: AppBar(
          title: Text(menuItems[_selectedIndex].label),
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white, // Forza il pulsante "hamburger" bianco
        ),
        drawer: Drawer(
          backgroundColor: primaryGreen, // Fondo verde garantito
          child: SafeArea(
            child: Column(
              children: [
                // Header Utente
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: Icon(FontAwesomeIcons.userGraduate, size: 30, color: Color(0xFF2E7D32)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${widget.userRole} - Anno ${widget.annoDiCorso}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(userEmail, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Colors.white30),
                // Voci Menu (Forzatamente Bianche)
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: menuItems.length,
                    itemBuilder: (context, index) {
                      final item = menuItems[index];
                      final isSelected = _selectedIndex == index;
                      return ListTile(
                        leading: Icon(item.icon, color: Colors.white),
                        title: Text(item.label, style: TextStyle(color: Colors.white, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                        selected: isSelected,
                        selectedTileColor: Colors.white.withOpacity(0.2), // Evidenziatore più marcato
                        onTap: () {
                          _navigateToIndex(index);
                          Navigator.pop(context); // Chiude il drawer al click
                        },
                      );
                    },
                  ),
                ),
                const Divider(color: Colors.white30),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.redAccent),
                  title: const Text('Esci', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  onTap: () => _logout(context),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
        body: Container(
          color: Colors.white,
          child: menuItems[_selectedIndex].page,
        ),
      );
    }
  }
}