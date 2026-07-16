import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class AllAttendanceWeb extends StatefulWidget {
  const AllAttendanceWeb({super.key});

  @override
  State<AllAttendanceWeb> createState() => _AllAttendanceWebState();
}

class _AllAttendanceWebState extends State<AllAttendanceWeb> {
  String _searchQuery = "";
  final Color primaryGreen = const Color(0xFF008240);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // HEADER E RICERCA
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Registro Presenze', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGreen)),
                const SizedBox(height: 8),
                Text('Storico lezioni e validazione frequenze.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              ],
            ),
            SizedBox(
              width: 300,
              child: TextField(
                onChanged: (val) => setState(() => _searchQuery = val),
                decoration: InputDecoration(
                  hintText: "Cerca lezione...",
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey[50],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // LISTA LEZIONI
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('lezioni').orderBy('createdAt', descending: true).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              final docs = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                return (data['lessonName'] ?? '').toLowerCase().contains(_searchQuery.toLowerCase());
              }).toList();

              if (docs.isEmpty) {
                return const Center(child: Text("Nessun appello trovato."));
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    elevation: 2,
                    child: ExpansionTile(
                      leading: Icon(FontAwesomeIcons.chalkboardUser, color: primaryGreen),
                      title: Text(data['lessonName'] ?? 'Lezione senza nome', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Data: ${data['createdAt'] != null ? DateFormat('dd/MM/yyyy HH:mm').format((data['createdAt'] as Timestamp).toDate()) : 'N/D'}"),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: StreamBuilder<QuerySnapshot>(
                            // Usiamo la collection radice 'presenze' filtrata per lessonId per comodità
                            stream: FirebaseFirestore.instance.collection('presenze').where('lessonId', isEqualTo: doc.id).snapshots(),
                            builder: (context, attSnapshot) {
                              if (!attSnapshot.hasData) return const LinearProgressIndicator();
                              final attDocs = attSnapshot.data!.docs;

                              if (attDocs.isEmpty) return const Text("Nessuna presenza registrata per questa lezione.");

                              return Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: attDocs.map((pDoc) {
                                  final pData = pDoc.data() as Map<String, dynamic>;
                                  return Chip(
                                    avatar: const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                    label: Text(pData['studentEmail'] ?? 'Studente'),
                                  );
                                }).toList(),
                              );
                            },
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
      ],
    );
  }
}