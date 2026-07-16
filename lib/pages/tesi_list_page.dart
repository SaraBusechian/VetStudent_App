import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'add_tesi_page.dart';

class TesiListPage extends StatefulWidget {
  const TesiListPage({super.key});

  @override
  State<TesiListPage> createState() => _TesiListPageState();
}

class _TesiListPageState extends State<TesiListPage> {
  String? _userRole;
  bool _isLoadingRole = true;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    _loadUserRole();
  }

  // Recupera il ruolo dell'utente loggato per verificare i permessi
  Future<void> _loadUserRole() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
        if (doc.exists && mounted) {
          setState(() {
            _userRole = doc.get('role');
          });
        }
      }
    } catch (e) {
      debugPrint("Errore nel recupero del ruolo: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRole = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // REGOLA: Le tesi possono essere inserite SOLO dai Docenti (e Admin)
    bool isAutorizzatoTesi = _userRole == 'Docente' || _userRole == 'Admin';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Bacheca Proposte Tesi"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingRole
          ? Center(child: CircularProgressIndicator(color: primaryGreen))
          : Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('public_tesi').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: primaryGreen));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(FontAwesomeIcons.graduationCap, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text("Nessuna proposta di tesi disponibile al momento.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                    ],
                  ),
                );
              }

              final tesiDocs = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: tesiDocs.length,
                itemBuilder: (context, index) {
                  final data = tesiDocs[index].data() as Map<String, dynamic>;

                  String specie = data['specie'] ?? 'Trasversale';
                  String tipo = data['tipo'] ?? 'Sperimentale';
                  int posti = data['posti'] ?? 1;

                  Color tagColor = tipo == 'Sperimentale' ? Colors.blue : Colors.orange;

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                    child: ExpansionTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: tagColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Icon(FontAwesomeIcons.bookOpen, color: tagColor, size: 20),
                      ),
                      title: Text(data['argomento'] ?? 'Senza Titolo', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Relatore: ${data['tutorName'] ?? 'Non specificato'}", style: const TextStyle(fontWeight: FontWeight.w500)),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text('${data['materia']} • $specie', style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.people, size: 10, color: Colors.black54),
                                      const SizedBox(width: 4),
                                      Text('$posti posti', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ],
                        ),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (data['description'] != null && data['description'].toString().isNotEmpty) ...[
                                const Text("Descrizione e Requisiti:", style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                Text(data['description'], style: const TextStyle(color: Colors.black87)),
                                const SizedBox(height: 16),
                              ],
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Chip(
                                      label: Text(tipo),
                                      backgroundColor: tagColor.withOpacity(0.1),
                                      labelStyle: TextStyle(color: tagColor, fontSize: 12, fontWeight: FontWeight.bold)
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryGreen,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    ),
                                    onPressed: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Funzione di contatto del relatore in attivazione.')),
                                      );
                                    },
                                    icon: const Icon(Icons.mail, size: 18),
                                    label: const Text("Contatta Relatore"),
                                  ),
                                ],
                              )
                            ],
                          ),
                        )
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      // Il tasto "+" appare solo se l'utente supera il controllo dei permessi
      floatingActionButton: !_isLoadingRole && isAutorizzatoTesi
          ? FloatingActionButton.extended(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddTesiPage()),
          );
        },
        tooltip: "Aggiungi Nuova Tesi",
        icon: const Icon(Icons.add),
        label: const Text("NUOVA PROPOSTA"),
      )
          : null,
    );
  }
}