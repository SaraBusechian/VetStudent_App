import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class AddUscitaPage extends StatefulWidget {
  const AddUscitaPage({super.key});

  @override
  State<AddUscitaPage> createState() => _AddUscitaPageState();
}

class _AddUscitaPageState extends State<AddUscitaPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  final _titoloController = TextEditingController();
  final _argomentoController = TextEditingController();
  final _luogoController = TextEditingController();
  final _postiController = TextEditingController();
  final _anniController = TextEditingController();
  final _dataController = TextEditingController();

  DateTime? _selectedDataUscita;

  String _selectedMateria = 'Medicina Interna';
  final List<String> _materie = [
    'Anatomia', 'Fisiologia', 'Etologia', 'Malattie Infettive',
    'Parassitologia', 'Anatomia Patologica', 'Ispezione Alimenti',
    'Farmacologia', 'Medicina Interna', 'Chirurgia',
    'Ostetricia', 'Genetica', 'Alimentazione', 'Zootecnia', 'Altro'
  ];

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _titoloController.dispose();
    _argomentoController.dispose();
    _luogoController.dispose();
    _postiController.dispose();
    _anniController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  Future<void> _selectDateTime(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2026),
    );
    if (pickedDate != null) {
      if(!mounted) return;
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.now(),
      );
      if (pickedTime != null) {
        setState(() {
          _selectedDataUscita = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
          _dataController.text = DateFormat('dd/MM/yyyy HH:mm').format(_selectedDataUscita!);
        });
      }
    }
  }

  Future<void> _saveUscita() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDataUscita == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleziona data e ora!')));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('public_uscite').add({
        'titolo': _titoloController.text.trim(),
        'luogo': _luogoController.text.trim(),
        'materia': _selectedMateria,
        'tipo': _argomentoController.text.trim().isEmpty ? 'Uscita Didattica' : _argomentoController.text.trim(),
        'anniAmmessi': _anniController.text.trim(),
        'dataUscita': Timestamp.fromDate(_selectedDataUscita!),
        'postiDisponibili': int.tryParse(_postiController.text) ?? 0,
        'iscrittiCount': 0,
        'tutorName': user.email ?? 'Tutor',
        'tutorId': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attività pubblicata!'), backgroundColor: Colors.green));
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
        title: const Text('Pubblica Attività'),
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
                      Icon(FontAwesomeIcons.locationDot, color: Color(0xFF008240), size: 28),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Nuova Uscita/Tirocinio',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF008240)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Crea un evento a cui gli studenti possono iscriversi.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const Divider(height: 32),

                  TextFormField(
                    controller: _titoloController,
                    decoration: const InputDecoration(labelText: 'Titolo Attività *', border: OutlineInputBorder()),
                    validator: (v) => v!.isEmpty ? 'Richiesto' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _argomentoController,
                    decoration: const InputDecoration(labelText: 'Argomento / Tipo (es. Chirurgia, Visita)', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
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
                        flex: 1,
                        child: TextFormField(
                          controller: _anniController,
                          decoration: const InputDecoration(labelText: 'Anni (es. 4,5)', border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _luogoController,
                          decoration: const InputDecoration(labelText: 'Luogo *', prefixIcon: Icon(Icons.map), border: OutlineInputBorder()),
                          validator: (v) => v!.isEmpty ? 'Richiesto' : null,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 1,
                        child: TextFormField(
                          controller: _postiController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Max Posti', border: OutlineInputBorder()),
                          validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Min 1',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _dataController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Data e Ora *',
                      prefixIcon: Icon(Icons.calendar_month),
                      border: OutlineInputBorder(),
                    ),
                    onTap: () => _selectDateTime(context),
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: _isLoading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.check_circle),
                      label: Text(_isLoading ? 'PUBBLICAZIONE...' : 'PUBBLICA ATTIVITÀ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      onPressed: _isLoading ? null : _saveUscita,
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