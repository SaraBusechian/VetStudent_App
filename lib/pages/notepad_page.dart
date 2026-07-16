import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class NotepadPage extends StatefulWidget {
  const NotepadPage({super.key});

  @override
  State<NotepadPage> createState() => _NotepadPageState();
}

class _NotepadPageState extends State<NotepadPage> {
  final User? user = FirebaseAuth.instance.currentUser;
  final Color primaryGreen = const Color(0xFF008240);

  // Funzione per aggiungere/modificare una nota
  void _showNoteDialog({DocumentSnapshot? doc}) {
    final titleCtrl = TextEditingController(text: doc != null ? doc['title'] : '');
    final contentCtrl = TextEditingController(text: doc != null ? doc['content'] : '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(doc == null ? 'Nuova Nota' : 'Modifica Nota', style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: 500, // Ottimizzazione Web per il dialog
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Titolo / Argomento',
                    hintText: 'Es. Soffio cardiaco',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contentCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Testo',
                    hintText: 'Scrivi qui i tuoi appunti...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.isEmpty && contentCtrl.text.isEmpty) return;

              if (doc == null) {
                // Nuova nota
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
                    .collection('notes')
                    .add({
                  'title': titleCtrl.text.trim(),
                  'content': contentCtrl.text.trim(),
                  'createdAt': FieldValue.serverTimestamp(),
                });
              } else {
                // Aggiorna nota esistente
                await doc.reference.update({
                  'title': titleCtrl.text.trim(),
                  'content': contentCtrl.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
              }
              if (mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
            child: const Text('Salva'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (user == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Blocco Note'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .collection('notes')
            .orderBy('createdAt', descending: true)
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
                  Icon(Icons.note_alt_outlined, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text("Nessuna nota salvata.", style: TextStyle(fontSize: 16, color: Colors.grey.shade500)),
                ],
              ),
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

                  // Formatta data
                  String dateStr = '-';
                  if (data['createdAt'] != null) {
                    dateStr = DateFormat('dd/MM/yyyy HH:mm').format((data['createdAt'] as Timestamp).toDate());
                  }

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: Colors.amber.shade100,
                        child: const Icon(Icons.edit_note, color: Colors.brown),
                      ),
                      title: Text(
                        data['title'] ?? 'Senza Titolo',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            data['content'] ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Text(dateStr, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.grey),
                        onPressed: () => doc.reference.delete(),
                      ),
                      onTap: () => _showNoteDialog(doc: doc),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showNoteDialog(),
        backgroundColor: primaryGreen,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}