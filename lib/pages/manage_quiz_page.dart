import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ManageQuizWeb extends StatefulWidget {
  const ManageQuizWeb({super.key});
  @override
  State<ManageQuizWeb> createState() => _ManageQuizWebState();
}

class _ManageQuizWebState extends State<ManageQuizWeb> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String _selectedMateria = 'Medicina Interna';
  String _selectedMode = 'Ibrida (Aula + Casa)';
  bool _isLoading = false;

  final List<String> _materie = ['Medicina Interna', 'Chirurgia', 'Buiatria', 'Infettive', 'Ispezione', 'Altro'];
  final List<String> _modes = ['Ibrida (Aula + Casa)', 'Solo Live', 'Solo Autovalutazione'];

  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  Future<void> _createQuiz() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_titleCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inserisci un titolo!'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('quizzes').add({
        'titolo': _titleCtrl.text.trim(),
        'materia': _selectedMateria,
        'modalita': _selectedMode,
        'descrizione': _descCtrl.text.trim(),
        'tutorName': user?.email ?? 'Docente',
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'Inattivo',
        'currentQuestionIndex': -1,
        'showResults': false,
        'questionCount': 0,
      });

      _titleCtrl.clear();
      _descCtrl.clear();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Quiz creato! Aggiungi le domande.'), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _openQuizEditor(BuildContext context, DocumentSnapshot doc) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => QuizEditorPage(quizId: doc.id, quizTitle: doc['titolo'])));
  }

  void _startLiveSession(BuildContext context, DocumentSnapshot doc) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => LiveQuizHostPage(quizId: doc.id, quizTitle: doc['titolo'])));
  }

  void _showQuizQr(BuildContext context, String quizId, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(children: [Icon(Icons.qr_code_2, color: primaryGreen), const SizedBox(width: 8), const Text("QR Quiz")]),
        content: SizedBox(
            width: 320,
            height: 380,
            child: Column(
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 16),
                QrImageView(data: 'QUIZ_$quizId', version: QrVersions.auto, size: 250), // Prefix fondamentale per lo scanner
                const SizedBox(height: 16),
                const Text(
                  "Mostra questo QR sulla LIM o agli studenti.\nDovranno scansionarlo con l'app per partecipare.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            )
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Chiudi"))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        const Text('Gestione Quiz', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
        const SizedBox(height: 32),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Lista Quiz (Left Column)
              Expanded(
                flex: 2,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('quizzes').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    if (snapshot.data!.docs.isEmpty) return const Center(child: Text("Nessun quiz creato."));

                    return ListView(
                      padding: const EdgeInsets.only(right: 16),
                      children: snapshot.data!.docs.map((doc) {
                        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.indigo.withOpacity(0.1),
                              child: const Icon(FontAwesomeIcons.layerGroup, color: Colors.indigo, size: 18),
                            ),
                            title: Text(data['titolo'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${data['materia']} • ${data['modalita']}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.play_arrow, size: 16, color: Colors.white),
                                  label: const Text("LIVE", style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                  onPressed: () => _startLiveSession(context, doc),
                                ),
                                const SizedBox(width: 8),
                                IconButton(icon: const Icon(Icons.edit_note, color: Colors.blueGrey), tooltip: 'Modifica Domande', onPressed: () => _openQuizEditor(context, doc)),
                                IconButton(icon: const Icon(Icons.qr_code_2, color: Colors.blue), tooltip: 'Mostra QR alla LIM', onPressed: () => _showQuizQr(context, doc.id, data['titolo'])),
                                IconButton(icon: const Icon(Icons.delete, color: Colors.red), tooltip: 'Elimina', onPressed: () => doc.reference.delete()),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
              // Form Creazione (Right Column)
              Expanded(
                flex: 1,
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Nuovo Quiz', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        TextField(
                            controller: _titleCtrl,
                            decoration: InputDecoration(labelText: 'Titolo', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), filled: true, fillColor: Colors.grey.shade50)
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField(
                            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                            value: _selectedMateria,
                            items: _materie.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                            onChanged: (v) => setState(() => _selectedMateria = v!)
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField(
                            decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                            value: _selectedMode,
                            items: _modes.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                            onChanged: (v) => setState(() => _selectedMode = v!)
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.save, color: Colors.white),
                              label: const Text('SALVA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                              onPressed: _isLoading ? null : _createQuiz,
                            )
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// --- CLASSI EXTRA (Editor e Live Host) ---
class QuizEditorPage extends StatefulWidget {
  final String quizId, quizTitle;
  const QuizEditorPage({super.key, required this.quizId, required this.quizTitle});
  @override
  State<QuizEditorPage> createState() => _QuizEditorPageState();
}
class _QuizEditorPageState extends State<QuizEditorPage> {
  // Nota: Questo è un placeholder per l'editor completo delle domande.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: Text("Editor: ${widget.quizTitle}"), backgroundColor: const Color(0xFF008240), foregroundColor: Colors.white),
        body: const Center(child: Text("Qui andrà l'editor per aggiungere/modificare le domande."))
    );
  }
}

class LiveQuizHostPage extends StatefulWidget {
  final String quizId, quizTitle;
  const LiveQuizHostPage({super.key, required this.quizId, required this.quizTitle});
  @override
  State<LiveQuizHostPage> createState() => _LiveQuizHostPageState();
}
class _LiveQuizHostPageState extends State<LiveQuizHostPage> {
  // Nota: Questo è un placeholder per la console di controllo del quiz live.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: Text("Live: ${widget.quizTitle}"), backgroundColor: Colors.purple, foregroundColor: Colors.white),
        body: const Center(child: Text("Qui andrà la console per mandare avanti le diapositive in tempo reale."))
    );
  }
}