import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// IMPORTA I 4 FILE COLLEGATI (Garantisci che i percorsi siano corretti)
import 'manage_uscite_page.dart';
import 'manage_thesis_page.dart';
import 'manage_resources_page.dart';
import 'manage_quiz_page.dart';

class TeacherPublishingHubWeb extends StatefulWidget {
  const TeacherPublishingHubWeb({super.key});

  @override
  State<TeacherPublishingHubWeb> createState() => _TeacherPublishingHubWebState();
}

class _TeacherPublishingHubWebState extends State<TeacherPublishingHubWeb> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  @override
  void initState() {
    super.initState();
    // 4 Schede per le 4 macro-aree di gestione
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- HEADER DELLA CABINA DI REGIA ---
        Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cabina di Regia Didattica',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGreen),
              ),
              const SizedBox(height: 8),
              Text(
                'Gestisci da un unico pannello tutte le tue pubblicazioni per gli studenti.',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
            ],
          ),
        ),

        // --- MENU A SCHEDE (TAB BAR) ---
        Container(
          height: 50,
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ]
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: primaryGreen,
            unselectedLabelColor: Colors.grey.shade600,
            indicatorColor: primaryGreen,
            indicatorWeight: 3,
            isScrollable: true, // Permette ai tab di non schiacciarsi su schermi piccoli
            tabAlignment: TabAlignment.start,
            tabs: const [
              Tab(
                child: Row(children: [Icon(Icons.location_on, size: 18), SizedBox(width: 8), Text('Uscite & Tirocini')]),
              ),
              Tab(
                child: Row(children: [Icon(FontAwesomeIcons.graduationCap, size: 16), SizedBox(width: 8), Text('Proposte Tesi')]),
              ),
              Tab(
                child: Row(children: [Icon(FontAwesomeIcons.bookOpen, size: 16), SizedBox(width: 8), Text('Risorse & Dispense')]),
              ),
              Tab(
                child: Row(children: [Icon(FontAwesomeIcons.gamepad, size: 16), SizedBox(width: 8), Text('Quiz & Live')]),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // --- CONTENUTO DELLE VISTE ---
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: const [
              ManageUsciteWeb(),    // Tab 1: Uscite
              ManageThesisWeb(),    // Tab 2: Tesi
              ManageResourcesWeb(), // Tab 3: Risorse
              ManageQuizWeb(),      // Tab 4: Quiz
            ],
          ),
        ),
      ],
    );
  }
}