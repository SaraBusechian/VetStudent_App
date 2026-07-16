import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

class BookAppointmentPage extends StatefulWidget {
  const BookAppointmentPage({super.key});

  @override
  State<BookAppointmentPage> createState() => _BookAppointmentPageState();
}

class _BookAppointmentPageState extends State<BookAppointmentPage> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  String? _selectedTeacherId;
  String? _selectedTeacherName;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final _reasonController = TextEditingController();

  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(), // Non si prenota nel passato
      lastDate: DateTime.now().add(const Duration(days: 60)), // Max 2 mesi
      // BLOCCO WEEKEND: Impedisce di selezionare Sabato (6) e Domenica (7)
      selectableDayPredicate: (DateTime val) {
        if (val.weekday == 6 || val.weekday == 7) {
          return false;
        }
        return true;
      },
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: primaryGreen),
          ),
          child: child!,
        );
      },
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: primaryGreen),
          ),
          child: child!,
        );
      },
    );
    if (time != null) setState(() => _selectedTime = time);
  }

  Future<void> _bookAppointment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedTeacherId == null || _selectedDate == null || _selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Seleziona Docente, Data e Ora.'), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser!;

    final appointmentDateTime = DateTime(
      _selectedDate!.year, _selectedDate!.month, _selectedDate!.day,
      _selectedTime!.hour, _selectedTime!.minute,
    );

    try {
      await FirebaseFirestore.instance.collection('appointments').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'teacherId': _selectedTeacherId,
        'teacherName': _selectedTeacherName,
        'appointmentDate': Timestamp.fromDate(appointmentDateTime),
        'reason': _reasonController.text.trim(),
        'status': 'In attesa di conferma', // Il docente dovrà approvare dalla sua dashboard
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Richiesta inviata! Attendi la conferma del docente.'), backgroundColor: Colors.green));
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Richiedi Ricevimento'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // <-- Ottimizzazione Web/PC
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.event_available, size: 60, color: Color(0xFF008240)),
                  const SizedBox(height: 16),
                  const Text(
                    'Prenota un appuntamento in presenza o online. L\'orario scelto è indicativo e la richiesta è sempre soggetta alla conferma del docente.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  const SizedBox(height: 32),

                  // Dropdown dinamico Docenti
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('users').where('role', isEqualTo: 'Docente').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const LinearProgressIndicator();

                      final docs = snapshot.data?.docs ?? [];
                      if (docs.isEmpty) return const Text('Nessun docente trovato a sistema.', style: TextStyle(color: Colors.red));

                      return DropdownButtonFormField<String>(
                        decoration: const InputDecoration(labelText: 'Seleziona Docente', border: OutlineInputBorder(), prefixIcon: Icon(Icons.school), filled: true, fillColor: Colors.white),
                        value: _selectedTeacherId,
                        items: docs.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          String nomeCompleto = "${data['cognome'] ?? ''} ${data['nome'] ?? ''}".trim();
                          if (nomeCompleto.isEmpty) nomeCompleto = data['email'] ?? 'Docente Sconosciuto';
                          return DropdownMenuItem(
                            value: doc.id,
                            child: Text("Prof. $nomeCompleto"),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedTeacherId = val;
                            _selectedTeacherName = docs.firstWhere((d) => d.id == val).get('email');
                            if (docs.firstWhere((d) => d.id == val).data().toString().contains('cognome')) {
                              _selectedTeacherName = "Prof. ${docs.firstWhere((d) => d.id == val).get('cognome')}";
                            }
                          });
                        },
                        validator: (v) => v == null ? 'Obbligatorio' : null,
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Data e Ora
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              children: [
                                const Icon(Icons.calendar_today, color: Colors.grey),
                                const SizedBox(width: 8),
                                Expanded(child: Text(_selectedDate == null ? 'Scegli Giorno' : DateFormat('dd/MM/yyyy').format(_selectedDate!), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: InkWell(
                          onTap: _pickTime,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              children: [
                                const Icon(Icons.access_time, color: Colors.grey),
                                const SizedBox(width: 8),
                                Expanded(child: Text(_selectedTime == null ? 'Scegli Ora' : _selectedTime!.format(context), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Motivo
                  TextFormField(
                    controller: _reasonController,
                    decoration: const InputDecoration(
                        labelText: 'Motivo dell\'incontro',
                        hintText: 'Es. Chiarimenti lezione 4, Revisione Mappa...',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                        filled: true,
                        fillColor: Colors.white
                    ),
                    maxLines: 4,
                    validator: (v) => v!.isEmpty ? 'Specifica il motivo' : null,
                  ),

                  const SizedBox(height: 32),

                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _bookAppointment,
                      icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send),
                      label: Text(_isLoading ? 'INVIO IN CORSO...' : 'INVIA RICHIESTA AL DOCENTE', style: const TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}