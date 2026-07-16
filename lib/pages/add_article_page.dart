import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class AddToLibraryPage extends StatefulWidget {
  const AddToLibraryPage({super.key});

  @override
  State<AddToLibraryPage> createState() => _AddToLibraryPageState();
}

class _AddToLibraryPageState extends State<AddToLibraryPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = true;
  String _userRole = 'Studente';
  String _userName = '';

  final _titleController = TextEditingController();
  final _urlController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedType = 'Articolo';
  bool _shareWithOthers = false;

  final List<String> _types = [
    'Articolo',
    'Libro',
    'Video',
    'Sito Web',
    'Mappa Concettuale / Schema',
    'Appunti',
    'Altro'
  ];

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    _fetchUserRole();
  }

  Future<void> _fetchUserRole() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _userRole = doc.data()?['role'] ?? 'Studente';
          _userName = doc.data()?['cognome'] ?? user.email?.split('@')[0] ?? 'Utente';
          _isLoading = false;
        });
        return;
      }
    }
    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveToLibrary() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      final dataMap = {
        'title': _titleController.text.trim(),
        'link': _urlController.text.trim(),
        'type': _selectedType,
        'personalNotes': _notesController.text.trim(),
        'savedAt': FieldValue.serverTimestamp(),
      };

      // 1. Salva SEMPRE nella libreria personale
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('personal_library')
          .add(dataMap);

      // 2. Condivisione pubblica o DSA
      if (_shareWithOthers) {
        bool isTeacher = _userRole == 'Docente' || _userRole == 'Admin' || _userRole == 'Tutor Aziendale';

        if (isTeacher) {
          await FirebaseFirestore.instance.collection('public_resources').add({
            ...dataMap,
            'authorName': _userName,
            'authorId': user.uid,
          });
        } else if (_selectedType == 'Mappa Concettuale / Schema') {
          await FirebaseFirestore.instance.collection('dsa_submissions').add({
            ...dataMap,
            'studentName': _userName,
            'studentId': user.uid,
            'status': 'Da Revisionare',
          });
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_shareWithOthers ? 'Risorsa salvata e condivisa!' : 'Salvato nella tua Biblioteca!'), backgroundColor: primaryGreen),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    bool isTeacher = _userRole == 'Docente' || _userRole == 'Admin' || _userRole == 'Tutor Aziendale';
    bool isMap = _selectedType == 'Mappa Concettuale / Schema';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuova Risorsa'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Desktop
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      Icon(FontAwesomeIcons.cloudArrowUp, color: Color(0xFF008240), size: 28),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Carica Materiale',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF008240)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text('Aggiungi un link o documento alla tua libreria personale.', style: TextStyle(fontSize: 14, color: Colors.grey)),
                  const Divider(height: 32),

                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Titolo Risorsa *', prefixIcon: Icon(Icons.title), border: OutlineInputBorder()),
                    validator: (value) => (value == null || value.isEmpty) ? 'Inserisci un titolo' : null,
                  ),
                  const SizedBox(height: 16),

                  DropdownButtonFormField<String>(
                    value: _selectedType,
                    decoration: const InputDecoration(labelText: 'Tipo Formato', border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)),
                    items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                    onChanged: (v) => setState(() {
                      _selectedType = v!;
                      if (!isTeacher && !isMap) _shareWithOthers = false;
                    }),
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _urlController,
                    decoration: const InputDecoration(labelText: 'Link / URL Esterno (Miro, PDF, Web) *', prefixIcon: Icon(Icons.link), border: OutlineInputBorder(), hintText: 'https://...'),
                    keyboardType: TextInputType.url,
                    validator: (value) => (value == null || value.isEmpty) ? 'Inserisci un URL' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(labelText: 'Note o Descrizione', prefixIcon: Icon(Icons.note_add), border: OutlineInputBorder()),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),

                  // PANNELLO DI CONDIVISIONE DINAMICO
                  if (isTeacher) ...[
                    Container(
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue.shade200)),
                      child: SwitchListTile(
                        title: const Text("Pubblica in Bacheca Studenti", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                        subtitle: const Text("Rendi l'articolo visibile a tutti gli iscritti.", style: TextStyle(fontSize: 12)),
                        value: _shareWithOthers,
                        activeColor: Colors.blue,
                        onChanged: (val) => setState(() => _shareWithOthers = val),
                      ),
                    ),
                  ] else if (isMap) ...[
                    Container(
                      decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.purple.shade200)),
                      child: SwitchListTile(
                        title: const Text("Invia ai Docenti per revisione", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                        subtitle: const Text("Utile per feedback su mappe DSA e schemi riassuntivi.", style: TextStyle(fontSize: 12)),
                        value: _shareWithOthers,
                        activeColor: Colors.purple,
                        onChanged: (val) => setState(() => _shareWithOthers = val),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save_alt),
                      label: const Text('SALVA RISORSA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _saveToLibrary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}