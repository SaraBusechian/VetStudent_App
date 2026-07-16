import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class TeachersDirectoryPage extends StatefulWidget {
  const TeachersDirectoryPage({super.key});

  @override
  State<TeachersDirectoryPage> createState() => _TeachersDirectoryPageState();
}

class _TeachersDirectoryPageState extends State<TeachersDirectoryPage> {
  final Color primaryGreen = const Color(0xFF008240);
  String _searchQuery = '';

  Future<void> _sendEmail(String? email) async {
    if (email == null || email.isEmpty) return;

    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=Contatto da App VetStudent',
    );

    if (!await launchUrl(emailUri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossibile aprire il client email')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Rubrica Docenti'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(FontAwesomeIcons.addressBook, size: 32, color: primaryGreen),
                        const SizedBox(width: 12),
                        const Text(
                          "Contatti Rapidi",
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Usa questa rubrica per inviare una mail veloce ai docenti per dubbi generici o comunicazioni brevi.",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                      decoration: InputDecoration(
                          labelText: 'Cerca per nome o email...',
                          prefixIcon: const Icon(Icons.search, size: 20),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          filled: true,
                          fillColor: Colors.grey.shade50
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', isEqualTo: 'Docente')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(child: CircularProgressIndicator(color: primaryGreen));
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.group_off, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text("Nessun docente registrato a sistema.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }

                    // Filtraggio locale sulla barra di ricerca
                    final docs = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      if (_searchQuery.isEmpty) return true;

                      final nomeCompleto = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".toLowerCase();
                      final email = (data['email'] ?? '').toLowerCase();

                      return nomeCompleto.contains(_searchQuery) || email.contains(_searchQuery);
                    }).toList();

                    // Ordina alfabeticamente per cognome
                    docs.sort((a, b) {
                      String nameA = ((a.data() as Map)['cognome'] ?? '').toString().toLowerCase();
                      String nameB = ((b.data() as Map)['cognome'] ?? '').toString().toLowerCase();
                      return nameA.compareTo(nameB);
                    });

                    if (docs.isEmpty) {
                      return const Center(child: Text("Nessun docente corrisponde alla ricerca.", style: TextStyle(color: Colors.grey)));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;

                        String nomeCompleto = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                        if (nomeCompleto.isEmpty) nomeCompleto = "Docente";
                        final email = data['email'] ?? 'Email non disponibile';

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: primaryGreen.withOpacity(0.1),
                              child: Icon(FontAwesomeIcons.userTie, color: primaryGreen, size: 20),
                            ),
                            title: Text("Prof. $nomeCompleto", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            subtitle: Text(email, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                            trailing: ElevatedButton.icon(
                              onPressed: () => _sendEmail(email),
                              icon: const Icon(Icons.mail),
                              label: const Text("MAIL"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue.shade700,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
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
    );
  }
}