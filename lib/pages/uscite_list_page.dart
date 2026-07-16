import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
// CORRETTO IL NOME DEL FILE QUI:
import 'add_uscite_page.dart';

class UsciteListPage extends StatefulWidget {
  const UsciteListPage({super.key});

  @override
  State<UsciteListPage> createState() => _UsciteListPageState();
}

class _UsciteListPageState extends State<UsciteListPage> {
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
    // REGOLA: Le uscite possono essere inserite da Docenti, Tutor Aziendali (e Admin)
    bool isAutorizzatoUscite = _userRole == 'Docente' || _userRole == 'Tutor Aziendale' || _userRole == 'Admin';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Uscite Didattiche e Tirocini"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoadingRole
          ? Center(child: CircularProgressIndicator(color: primaryGreen))
          : Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('public_uscite').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: primaryGreen));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text("Nessuna uscita didattica programmata al momento.",
                      style: TextStyle(color: Colors.grey, fontSize: 16)),
                );
              }

              final usciteDocs = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: usciteDocs.length,
                itemBuilder: (context, index) {
                  final data = usciteDocs[index].data() as Map<String, dynamic>;
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: primaryGreen.withOpacity(0.1),
                        child: Icon(Icons.location_on, color: primaryGreen),
                      ),
                      title: Text(data['titolo'] ?? 'Senza Titolo',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text("Luogo: ${data['luogo'] ?? 'Non specificato'}\nData: ${data['data_evento'] ?? 'Da definire'}"),
                      ),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Richiesta di partecipazione inoltrata.')),
                          );
                        },
                        child: const Text("Prenota"),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      // Il tasto "+" appare per Docenti e Tutor, ma scompare per Studenti e Alumni
      floatingActionButton: !_isLoadingRole && isAutorizzatoUscite
          ? FloatingActionButton(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddUscitaPage()),
          );
        },
        tooltip: "Aggiungi Nuova Uscita",
        child: const Icon(Icons.add),
      )
          : null,
    );
  }
}