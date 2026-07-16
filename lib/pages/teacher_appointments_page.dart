import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class TeacherAppointmentsPage extends StatefulWidget {
  const TeacherAppointmentsPage({super.key});

  @override
  State<TeacherAppointmentsPage> createState() => _TeacherAppointmentsPageState();
}

class _TeacherAppointmentsPageState extends State<TeacherAppointmentsPage> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  Future<void> _updateStatus(String docId, String newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('appointments').doc(docId).update({
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newStatus == 'Confermato' ? 'Appuntamento confermato!' : 'Appuntamento rifiutato.'),
            backgroundColor: newStatus == 'Confermato' ? Colors.green : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Gestione Ricevimenti'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('appointments')
                .where('teacherId', isEqualTo: currentUser!.uid)
                .orderBy('appointmentDate', descending: false)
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
                      Icon(Icons.event_busy, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text("Nessuna richiesta di ricevimento.", style: TextStyle(fontSize: 16, color: Colors.grey.shade600)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  final doc = snapshot.data!.docs[index];
                  final data = doc.data() as Map<String, dynamic>;

                  final DateTime appointmentDate = (data['appointmentDate'] as Timestamp).toDate();
                  final String status = data['status'] ?? 'In attesa di conferma';
                  final bool isPending = status == 'In attesa di conferma';

                  Color statusColor = Colors.orange;
                  IconData statusIcon = Icons.access_time_filled;
                  if (status == 'Confermato') {
                    statusColor = Colors.green;
                    statusIcon = Icons.check_circle;
                  } else if (status == 'Rifiutato') {
                    statusColor = Colors.red;
                    statusIcon = Icons.cancel;
                  }

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(data['studentEmail'] ?? 'Studente', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                    Text(DateFormat('EEEE dd MMMM yyyy, HH:mm', 'it_IT').format(appointmentDate), style: const TextStyle(color: Colors.black87)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                child: Row(
                                  children: [
                                    Icon(statusIcon, color: statusColor, size: 14),
                                    const SizedBox(width: 4),
                                    Text(status, style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              )
                            ],
                          ),
                          const Divider(height: 24),
                          const Text("Motivo dell'incontro:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Text(data['reason'] ?? 'Nessun motivo specificato.', style: const TextStyle(fontStyle: FontStyle.italic)),

                          if (isPending) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _updateStatus(doc.id, 'Rifiutato'),
                                  icon: const Icon(Icons.close, size: 18),
                                  label: const Text('Rifiuta'),
                                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red)),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton.icon(
                                  onPressed: () => _updateStatus(doc.id, 'Confermato'),
                                  icon: const Icon(Icons.check, size: 18),
                                  label: const Text('Conferma'),
                                  style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
                                ),
                              ],
                            )
                          ]
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}