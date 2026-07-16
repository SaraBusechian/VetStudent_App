import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class TirocinioDiaryPage extends StatefulWidget {
  const TirocinioDiaryPage({super.key});

  @override
  State<TirocinioDiaryPage> createState() => _TirocinioDiaryPageState();
}

class _TirocinioDiaryPageState extends State<TirocinioDiaryPage> {
  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  void _openAddDiaryEntryDialog() {
    showDialog(
      context: context,
      builder: (context) => const _AddDiaryEntryDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Scaffold(body: Center(child: Text("Errore utente")));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Diario del Tirocinio'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(FontAwesomeIcons.bookOpenReader, size: 32, color: primaryGreen),
                        const SizedBox(width: 12),
                        const Text(
                          "Libretto Attività Pratiche",
                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Registra qui le ore di tirocinio per attività non cliniche (es. Macello, Ispezione Alimenti, Turni in stalla, Eventi).",
                      style: TextStyle(color: Colors.grey, fontSize: 14),
                    ),
                  ],
                ),
              ),

              // Lista delle giornate registrate
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('tirocinio_logs')
                      .where('studentId', isEqualTo: user.uid)
                      .orderBy('date', descending: true)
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
                            Icon(FontAwesomeIcons.clipboardList, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            const Text("Nessuna attività registrata nel diario.", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                      );
                    }

                    final docs = snapshot.data!.docs;

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;

                        final String status = data['status'] ?? 'In attesa';
                        Color statusColor = Colors.orange;
                        IconData statusIcon = Icons.hourglass_empty;

                        if (status == 'Approvato') {
                          statusColor = Colors.green;
                          statusIcon = Icons.check_circle;
                        } else if (status == 'Da Revisionare' || status == 'Rifiutato') {
                          statusColor = Colors.red;
                          statusIcon = Icons.error_outline;
                        }

                        final DateTime date = (data['date'] as Timestamp).toDate();

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                "${data['hours']}h",
                                style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen, fontSize: 16),
                              ),
                            ),
                            title: Text(data['activityType'] ?? 'Attività', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text("Data: ${DateFormat('dd/MM/yyyy').format(date)} | Luogo: ${data['location']}"),
                                const SizedBox(height: 8),
                                Text(data['description'] ?? '', style: const TextStyle(fontStyle: FontStyle.italic)),
                              ],
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(statusIcon, color: statusColor),
                                const SizedBox(height: 4),
                                Text(status, style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.bold)),
                              ],
                            ),
                            isThreeLine: true,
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDiaryEntryDialog,
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("AGGIUNGI GIORNATA"),
      ),
    );
  }
}

class _AddDiaryEntryDialog extends StatefulWidget {
  const _AddDiaryEntryDialog();

  @override
  State<_AddDiaryEntryDialog> createState() => _AddDiaryEntryDialogState();
}

class _AddDiaryEntryDialogState extends State<_AddDiaryEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  DateTime? _selectedDate;
  final _hoursController = TextEditingController();
  final _locationController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedActivityType = 'Ispezione Alimenti (Macello)';
  final List<String> _activityTypes = [
    'Ispezione Alimenti (Macello)',
    'Manifestazione / Evento Sportivo',
    'Turno Stalla / Allevamento',
    'Laboratorio / Ricerca',
    'Necroscopia',
    'Altro'
  ];

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _hoursController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime.now(), // Non si possono registrare giorni futuri
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _saveEntry() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleziona la data dell\'attività.'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser!;

    try {
      await FirebaseFirestore.instance.collection('tirocinio_logs').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'date': Timestamp.fromDate(_selectedDate!),
        'hours': int.parse(_hoursController.text.trim()),
        'activityType': _selectedActivityType,
        'location': _locationController.text.trim(),
        'description': _descriptionController.text.trim(),
        'status': 'In attesa',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Giornata registrata con successo!'), backgroundColor: Colors.green));
        Navigator.pop(context); // Chiude il dialog
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFF8FAFC),
      title: Text("Registra Attività", style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: SizedBox(
        width: 500, // Comodo su Web
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedActivityType,
                  decoration: const InputDecoration(labelText: 'Tipo di Attività *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                  items: _activityTypes.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
                  onChanged: (val) => setState(() => _selectedActivityType = val!),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: InkWell(
                        onTap: _pickDate,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(4)),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, color: Colors.grey, size: 20),
                              const SizedBox(width: 8),
                              Expanded(child: Text(_selectedDate == null ? 'Data Attività *' : DateFormat('dd/MM/yyyy').format(_selectedDate!))),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 1,
                      child: TextFormField(
                        controller: _hoursController,
                        decoration: const InputDecoration(labelText: 'Ore fatte *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white, suffixText: 'h'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (int.tryParse(v ?? '') ?? 0) > 0 ? null : 'Min 1h',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _locationController,
                  decoration: const InputDecoration(labelText: 'Luogo / Struttura *', hintText: 'Es. Macello di zona, Fiera di Roma', border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                  validator: (v) => v!.isEmpty ? 'Obbligatorio' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Descrizione Attività',
                    hintText: 'Cosa hai fatto nello specifico? (Es. Ispezione carcasse, controllo chip e passaporti...)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  validator: (v) => v!.isEmpty ? 'Obbligatorio' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton.icon(
          onPressed: _isLoading ? null : _saveEntry,
          icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.save, color: Colors.white, size: 18),
          label: Text(_isLoading ? "Salvataggio..." : "SALVA GIORNATA", style: const TextStyle(color: Colors.white)),
          style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
        )
      ],
    );
  }
}