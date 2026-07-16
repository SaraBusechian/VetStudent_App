import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import 'add_article_page.dart';

class MyLibraryPage extends StatefulWidget {
  const MyLibraryPage({super.key});

  @override
  State<MyLibraryPage> createState() => _MyLibraryPageState();
}

class _MyLibraryPageState extends State<MyLibraryPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: const Text("Biblioteca e Bacheca"),
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: "Archivio Personale", icon: Icon(Icons.folder_shared)),
              Tab(text: "Bacheca Pubblica", icon: Icon(Icons.campaign)),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const AddToLibraryPage()));
          },
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text("AGGIUNGI"),
        ),
        body: TabBarView(
          children: [
            _buildPrivateLibrary(),
            _buildPublicBoard(),
          ],
        ),
      ),
    );
  }

  // --- TAB 1: LIBRERIA PRIVATA DELL'UTENTE ---
  Widget _buildPrivateLibrary() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .collection('personal_library')
          .orderBy('savedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: FontAwesomeIcons.bookOpenReader,
            title: "La tua biblioteca personale è vuota.",
            subtitle: "Salva qui articoli, mappe concettuali e link utili.",
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;
                return _buildResourceCard(doc, data, isPrivate: true);
              },
            ),
          ),
        );
      },
    );
  }

  // --- TAB 2: BACHECA CONDIVISA (Articoli dei docenti) ---
  Widget _buildPublicBoard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('public_resources')
          .orderBy('savedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return _buildEmptyState(
            icon: FontAwesomeIcons.chalkboardUser,
            title: "Nessuna risorsa in bacheca.",
            subtitle: "I docenti non hanno ancora condiviso materiale.",
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: snapshot.data!.docs.length,
              itemBuilder: (context, index) {
                final doc = snapshot.data!.docs[index];
                final data = doc.data() as Map<String, dynamic>;
                return _buildResourceCard(doc, data, isPrivate: false);
              },
            ),
          ),
        );
      },
    );
  }

  // --- WIDGET CARD CONDIVISO ---
  Widget _buildResourceCard(DocumentSnapshot doc, Map<String, dynamic> data, {required bool isPrivate}) {
    String type = data['type'] ?? 'Articolo';
    IconData icon;
    Color iconColor;

    switch (type) {
      case 'Video': icon = Icons.play_circle_fill; iconColor = Colors.red; break;
      case 'Libro': icon = FontAwesomeIcons.book; iconColor = Colors.brown; break;
      case 'Sito Web': icon = Icons.language; iconColor = Colors.blue; break;
      case 'Mappa Concettuale / Schema': icon = FontAwesomeIcons.sitemap; iconColor = Colors.purple; break;
      case 'Appunti': icon = Icons.note; iconColor = Colors.amber; break;
      default: icon = FontAwesomeIcons.fileLines; iconColor = primaryGreen;
    }

    String dateStr = data['savedAt'] != null
        ? DateFormat('dd/MM/yyyy').format((data['savedAt'] as Timestamp).toDate())
        : '';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ExpansionTile(
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(data['title'] ?? 'Senza Titolo', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text("$type • $dateStr", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            if (!isPrivate && data['authorName'] != null)
              Text("Condiviso da: Prof. ${data['authorName']}", style: const TextStyle(fontSize: 11, color: Colors.blueGrey, fontWeight: FontWeight.bold)),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (data['personalNotes'] != null && data['personalNotes'].toString().isNotEmpty) ...[
                  Text(isPrivate ? "Le tue note:" : "Descrizione/Note Docente:", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
                    child: Text(data['personalNotes'], style: const TextStyle(fontStyle: FontStyle.italic)),
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (isPrivate)
                      TextButton.icon(
                        icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                        label: const Text("Rimuovi", style: TextStyle(color: Colors.red)),
                        onPressed: () => _confirmDelete(doc.reference),
                      )
                    else
                      OutlinedButton.icon(
                        icon: const Icon(Icons.bookmark_add, size: 18),
                        label: const Text("Salva nei Miei"),
                        style: OutlinedButton.styleFrom(foregroundColor: primaryGreen, side: BorderSide(color: primaryGreen)),
                        onPressed: () => _copyToPrivateLibrary(data),
                      ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text("APRI LINK"),
                      style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
                      onPressed: () => _launchURL(data['link']),
                    ),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String title, required String subtitle}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 60, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Future<void> _launchURL(String? urlString) async {
    if (urlString == null || urlString.isEmpty) return;
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossibile aprire il link')));
    }
  }

  void _confirmDelete(DocumentReference ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Rimuovi Risorsa"),
        content: const Text("Vuoi rimuovere questo elemento dalla tua biblioteca?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Annulla")),
          TextButton(onPressed: () { ref.delete(); Navigator.pop(ctx); }, child: const Text("Rimuovi", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  Future<void> _copyToPrivateLibrary(Map<String, dynamic> data) async {
    if (currentUser == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .collection('personal_library')
          .add({
        'title': data['title'],
        'link': data['link'],
        'type': data['type'],
        'personalNotes': data['personalNotes'], // Copia anche la descrizione del prof
        'savedAt': FieldValue.serverTimestamp(),
      });
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Salvato nel tuo Archivio Personale!"), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Errore: $e"), backgroundColor: Colors.red));
    }
  }
}