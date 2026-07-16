import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class StudentOsceResultsPage extends StatelessWidget {
  const StudentOsceResultsPage({super.key});

  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return Scaffold(
      appBar: AppBar(
        title: const Text('I Miei Risultati OSCE'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      backgroundColor: const Color(0xFFF8FAFC),
      body: StreamBuilder<QuerySnapshot>(
        // Cerchiamo le valutazioni dove l'identificativo corrisponde all'email dello studente
        stream: FirebaseFirestore.instance
            .collection('osce_evaluations')
            .where('studentIdentifier', isEqualTo: user.email)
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
                  Icon(Icons.assignment_outlined, size: 80, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text("Nessuna valutazione OSCE trovata.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                  const SizedBox(height: 8),
                  const Text("I tuoi risultati appariranno qui dopo l'esame.", style: TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            );
          }

          // Ordiniamo localmente per evitare di dover creare un Index composito su Firebase
          var docs = snapshot.data!.docs.toList();
          docs.sort((a, b) {
            Timestamp? tA = (a.data() as Map<String, dynamic>)['createdAt'];
            Timestamp? tB = (b.data() as Map<String, dynamic>)['createdAt'];
            if (tA == null || tB == null) return 0;
            return tB.compareTo(tA); // Decrescente (più recenti prima)
          });

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Desktop
              child: ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;

                  String dateStr = 'Data non disponibile';
                  if (data['createdAt'] != null) {
                    dateStr = DateFormat('dd/MM/yyyy HH:mm').format((data['createdAt'] as Timestamp).toDate());
                  }

                  final criteria = data['criteria'] as Map<String, dynamic>? ?? {};
                  final int totalScore = data['totalScore'] ?? 0;
                  final int maxScore = criteria.length;

                  // Calcolo percentuale per il colore
                  double percentage = maxScore > 0 ? (totalScore / maxScore) * 100 : 0;
                  Color scoreColor = Colors.red;
                  if (percentage >= 80) scoreColor = Colors.green;
                  else if (percentage >= 60) scoreColor = Colors.orange;

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: scoreColor.withOpacity(0.1),
                        child: Text(
                          "$totalScore",
                          style: TextStyle(color: scoreColor, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ),
                      title: Text(data['stationTitle'] ?? 'Stazione Sconosciuta', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      subtitle: Text("Esaminatore: ${data['examinerName'] ?? 'N/D'}\n$dateStr", style: const TextStyle(fontSize: 12)),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Dettaglio Checklist:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                              const Divider(),
                              ...criteria.entries.map((entry) {
                                bool passed = entry.value == true;
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(passed ? Icons.check_circle : Icons.cancel, color: passed ? Colors.green : Colors.red, size: 18),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(entry.key, style: TextStyle(color: passed ? Colors.black87 : Colors.red.shade900, decoration: passed ? null : TextDecoration.lineThrough))),
                                    ],
                                  ),
                                );
                              }),

                              if (data['notes'] != null && data['notes'].toString().isNotEmpty) ...[
                                const SizedBox(height: 16),
                                const Text("Feedback Esaminatore:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                const SizedBox(height: 4),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                                  child: Text(data['notes'], style: const TextStyle(fontStyle: FontStyle.italic)),
                                )
                              ]
                            ],
                          ),
                        )
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}