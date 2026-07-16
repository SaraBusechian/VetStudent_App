import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class StudentsDirectoryPage extends StatefulWidget {
  const StudentsDirectoryPage({super.key});

  @override
  State<StudentsDirectoryPage> createState() => _StudentsDirectoryPageState();
}

class _StudentsDirectoryPageState extends State<StudentsDirectoryPage> {
  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  // Filtro: 'Tutti', '1', '2', '3', '4', '5', '6'
  String _selectedYear = 'Tutti';
  String _searchQuery = '';

  Future<void> _sendEmail(String? email) async {
    if (email == null || email.isEmpty) return;

    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: email,
      query: 'subject=Comunicazione dal Docente (App VetStudent)',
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
        title: const Text('Rubrica Studenti'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // HEADER E FILTRI
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Lista Iscritti",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Filtra gli studenti per anno di corso o cercali per nome.",
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 16),

                    Column(
                      children: [
                        // Filtro Anno
                        DropdownButtonFormField<String>(
                          isExpanded: true, // Previene l'overflow del testo interno
                          value: _selectedYear,
                          decoration: InputDecoration(
                            labelText: 'Anno di Corso',
                            prefixIcon: const Icon(Icons.school, size: 20),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          items: ['Tutti', '1', '2', '3', '4', '5', '6'].map((y) {
                            return DropdownMenuItem(
                              value: y,
                              child: Text(y == 'Tutti' ? 'Tutti gli anni' : '$y° Anno'),
                            );
                          }).toList(),
                          onChanged: (val) => setState(() => _selectedYear = val!),
                        ),
                        const SizedBox(height: 12),
                        // Ricerca Testuale
                        TextField(
                          onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                          decoration: InputDecoration(
                            labelText: 'Cerca nome o email...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // LISTA STUDENTI
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .where('role', whereIn: ['Studente', 'Erasmus'])
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.group_off, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text("Nessuno studente trovato.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }

                    // Filtraggio in locale su Anno e Ricerca Testuale
                    final docs = snapshot.data!.docs.where((doc) {
                      final data = doc.data() as Map<String, dynamic>;

                      // Filtro per Anno
                      if (_selectedYear != 'Tutti') {
                        final anno = data['annoDiCorso']?.toString() ?? '1';
                        if (anno != _selectedYear) return false;
                      }

                      // Filtro testuale
                      if (_searchQuery.isNotEmpty) {
                        final nomeCompleto = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".toLowerCase();
                        final email = (data['email'] ?? '').toLowerCase();
                        if (!nomeCompleto.contains(_searchQuery) && !email.contains(_searchQuery)) {
                          return false;
                        }
                      }

                      return true;
                    }).toList();

                    // Ordina in ordine alfabetico per cognome
                    docs.sort((a, b) {
                      String nameA = ((a.data() as Map)['cognome'] ?? '').toString().toLowerCase();
                      String nameB = ((b.data() as Map)['cognome'] ?? '').toString().toLowerCase();
                      return nameA.compareTo(nameB);
                    });

                    if (docs.isEmpty) {
                      return const Center(child: Text("Nessuno studente corrisponde ai filtri.", style: TextStyle(color: Colors.grey)));
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;

                        String nomeCompleto = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                        if (nomeCompleto.isEmpty) nomeCompleto = "Studente (No Nome)";

                        final email = data['email'] ?? 'Email non disponibile';
                        final anno = data['annoDiCorso']?.toString() ?? '?';
                        final role = data['role'] ?? 'Studente';

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue.shade50,
                              child: Icon(FontAwesomeIcons.userGraduate, color: Colors.blue.shade700, size: 18),
                            ),
                            title: Text(nomeCompleto, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(email, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(4)),
                                      child: Text("Anno $anno", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber.shade900)),
                                    ),
                                    if (role == 'Erasmus') ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(color: Colors.purple.shade100, borderRadius: BorderRadius.circular(4)),
                                        child: Text("ERASMUS", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.purple.shade900)),
                                      ),
                                    ]
                                  ],
                                )
                              ],
                            ),
                            trailing: IconButton(
                              icon: Icon(Icons.mail, color: primaryGreen),
                              tooltip: 'Invia Email',
                              onPressed: () => _sendEmail(email),
                              style: IconButton.styleFrom(
                                backgroundColor: primaryGreen.withOpacity(0.1),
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