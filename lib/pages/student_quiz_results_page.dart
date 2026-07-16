import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class StudentQuizResultsPage extends StatelessWidget {
  const StudentQuizResultsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Storico Quiz'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('quiz_results')
            .where('studentId', isEqualTo: user.uid)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(FontAwesomeIcons.medal, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text("Nessun quiz completato.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          final results = snapshot.data!.docs;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
              child: ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final data = results[index].data() as Map<String, dynamic>;

                  final int score = data['score'] ?? 0;
                  final int total = data['total'] ?? 1;
                  final double percentage = score / total;

                  Color scoreColor = Colors.green;
                  if (percentage < 0.6) scoreColor = Colors.red;
                  else if (percentage < 0.8) scoreColor = Colors.orange;

                  String dateStr = '-';
                  if (data['timestamp'] != null) {
                    dateStr = DateFormat('dd/MM/yyyy HH:mm').format((data['timestamp'] as Timestamp).toDate());
                  }

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: scoreColor.withOpacity(0.1),
                        child: Icon(FontAwesomeIcons.rankingStar, color: scoreColor, size: 20),
                      ),
                      title: Text(data['quizTitle'] ?? 'Quiz', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Svolto il: $dateStr\nRisposte corrette: $score su $total"),
                      trailing: Text(
                        "${(percentage * 100).round()}%",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: scoreColor),
                      ),
                      isThreeLine: true,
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