import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class AddTesiPage extends StatefulWidget {
  const AddTesiPage({super.key});

  @override
  State<AddTesiPage> createState() => _AddTesiPageState();
}

class _AddTesiPageState extends State<AddTesiPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _argomentoController = TextEditingController();
  final _descrizioneController = TextEditingController();
  final _postiController = TextEditingController(text: '1');

  String _selectedMateria = 'Medicina Interna';
  String _selectedSpecie = 'N/A (Tutte/Nessuna)';
  String _selectedTipo = 'Sperimentale';

  final List<String> _materie = [
    'Anatomia', 'Fisiologia', 'Etologia', 'Malattie Infettive',
    'Parassitologia', 'Anatomia Patologica', 'Ispezione Alimenti',
    'Farmacologia', 'Medicina Interna', 'Chirurgia',
    'Ostetricia', 'Genetica', 'Alimentazione', 'Zootecnia', 'Altro'
  ];

  final List<String> _specieList = [
    'N/A (Tutte/Nessuna)', 'Bovino', 'Piccoli Ruminanti', 'Equini',
    'Cane', 'Gatto', 'Animali Esotici', 'Altro'
  ];

  final List<String> _tipiTesi = ['Sperimentale', 'Compilativa'];

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _argomentoController.dispose();
    _descrizioneController.dispose();
    _postiController.dispose();
    super.dispose();
  }

  Future<void> _saveTesi() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    int posti = int.tryParse(_postiController.text) ?? 1;
    if (posti < 1) posti = 1;

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('public_tesi').add({
        'argomento': _argomentoController.text.trim(),
        'materia': _selectedMateria,
        'specie': _selectedSpecie == 'N/A (Tutte/Nessuna)' ? null : _selectedSpecie,
        'tipo': _selectedTipo,
        'posti': posti,
        'description': _descrizioneController.text.trim(),
        'tutorName': user.email ?? 'Docente',
        'tutorEmail': user.email,
        'tutorId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Proposta pubblicata con successo!'), backgroundColor: Colors.green));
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nuova Tesi'),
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
                      Icon(FontAwesomeIcons.graduationCap, color: Color(0xFF008240), size: 28),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Pubblica Proposta',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF008240)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Inserisci i dettagli della tesi per renderla visibile agli studenti.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const Divider(height: 32),

                  TextFormField(
                    controller: _argomentoController,
                    decoration: const InputDecoration(labelText: 'Argomento / Titolo *', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Richiesto' : null,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedMateria,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Materia', border: OutlineInputBorder()),
                          items: _materie.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) => setState(() => _selectedMateria = v!),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedSpecie,
                          isExpanded: true,
                          decoration: const InputDecoration(labelText: 'Specie', border: OutlineInputBorder()),
                          items: _specieList.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                          onChanged: (v) => setState(() => _selectedSpecie = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedTipo,
                          decoration: const InputDecoration(labelText: 'Tipo Tesi', border: OutlineInputBorder()),
                          items: _tipiTesi.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                          onChanged: (v) => setState(() => _selectedTipo = v!),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 100,
                        child: TextFormField(
                          controller: _postiController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Posti', border: OutlineInputBorder(), suffixIcon: Icon(Icons.people)),
                          validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Min 1',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _descrizioneController,
                    decoration: const InputDecoration(labelText: 'Descrizione (Obiettivi, Requisiti)', border: OutlineInputBorder(), alignLabelWithHint: true),
                    maxLines: 5,
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.publish),
                      label: Text(_isLoading ? 'PUBBLICAZIONE...' : 'PUBBLICA PROPOSTA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      onPressed: _isLoading ? null : _saveTesi,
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