import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';

class ManageUsciteWeb extends StatefulWidget {
  const ManageUsciteWeb({super.key});
  @override
  State<ManageUsciteWeb> createState() => _ManageUsciteWebState();
}

class _ManageUsciteWebState extends State<ManageUsciteWeb> {
  final _titleCtrl = TextEditingController();
  final _argomentoCtrl = TextEditingController();
  final _luogoCtrl = TextEditingController();
  final _seatsCtrl = TextEditingController();
  final _yearsCtrl = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _selectedMateria = 'Medicina Interna';
  bool _isLoading = false;

  final Color primaryGreen = const Color(0xFF008240);

  final List<String> _materie = [
    'Anatomia', 'Fisiologia', 'Etologia', 'Malattie Infettive',
    'Parassitologia', 'Anatomia Patologica', 'Ispezione degli Alimenti',
    'Farmacologia e Tossicologia', 'Medicina Interna', 'Chirurgia',
    'Ostetricia e Ginecologia', 'Genetica', 'Alimentazione', 'Zootecnia', 'Altro'
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _argomentoCtrl.dispose();
    _luogoCtrl.dispose();
    _seatsCtrl.dispose();
    _yearsCtrl.dispose();
    super.dispose();
  }

  Future<void> _addUscita() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_titleCtrl.text.trim().isEmpty || _luogoCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titolo e Luogo sono obbligatori!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('public_uscite').add({
        'titolo': _titleCtrl.text.trim(),
        'luogo': _luogoCtrl.text.trim(),
        'materia': _selectedMateria,
        'tipo': _argomentoCtrl.text.trim().isEmpty ? 'Uscita Didattica' : _argomentoCtrl.text.trim(),
        'anniAmmessi': _yearsCtrl.text.trim(),
        'dataUscita': Timestamp.fromDate(_selectedDate),
        'postiDisponibili': int.tryParse(_seatsCtrl.text) ?? 0,
        'iscrittiCount': 0,
        'tutorName': user?.email ?? 'Tutor',
        'tutorId': user?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _resetForm();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attività pubblicata con successo!'), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _titleCtrl.clear();
    _argomentoCtrl.clear();
    _luogoCtrl.clear();
    _seatsCtrl.clear();
    _yearsCtrl.clear();
    setState(() {
      _selectedDate = DateTime.now();
      _selectedMateria = 'Medicina Interna';
    });
  }

  Future<void> _pickDateTime() async {
    DateTime? d = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime.now(),
        lastDate: DateTime(2026),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(
              colorScheme: ColorScheme.light(primary: primaryGreen),
            ),
            child: child!,
          );
        }
    );

    if(d != null) {
      if(!mounted) return;
      TimeOfDay? t = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(_selectedDate),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(primary: primaryGreen),
              ),
              child: child!,
            );
          }
      );

      if(t != null) {
        setState(() => _selectedDate = DateTime(d.year, d.month, d.day, t.hour, t.minute));
      }
    }
  }

  void _confirmDelete(DocumentReference ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Annulla Attività"),
        content: const Text("Sei sicuro di voler rimuovere questa attività? Gli studenti prenotati non la vedranno più."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Indietro")),
          TextButton(onPressed: () {
            ref.delete();
            Navigator.pop(ctx);
          }, child: const Text("Elimina", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Uscite & Attività', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueGrey[800])),
                const SizedBox(height: 8),
                Text('Programma le attività pratiche e monitora le iscrizioni.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              ],
            ),
          ],
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('public_uscite').orderBy('dataUscita').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    if (snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_busy, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text('Nessuna uscita programmata.', style: TextStyle(color: Colors.grey[500])),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(right: 16),
                      itemCount: snapshot.data!.docs.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        var doc = snapshot.data!.docs[index];
                        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

                        DateTime dt = (data['dataUscita'] as Timestamp).toDate();
                        int maxPosti = data['postiDisponibili'] ?? 0;

                        return StreamBuilder<QuerySnapshot>(
                            stream: doc.reference.collection('prenotazioni').snapshots(),
                            builder: (context, snapPrenotazioni) {
                              int iscritti = snapPrenotazioni.hasData ? snapPrenotazioni.data!.docs.length : (data['iscrittiCount'] ?? 0);
                              int rimasti = maxPosti - iscritti;
                              bool isFull = rimasti <= 0;

                              String dayStr = DateFormat('dd').format(dt);
                              String monthStr = DateFormat('MMM').format(dt).toUpperCase();
                              String timeStr = DateFormat('HH:mm').format(dt);

                              return Card(
                                elevation: 2,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: ListTile(
                                    leading: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                          color: isFull ? Colors.red.withOpacity(0.1) : primaryGreen.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: isFull ? Colors.red.withOpacity(0.3) : primaryGreen.withOpacity(0.3))
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(dayStr, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isFull ? Colors.red : primaryGreen)),
                                          Text(monthStr, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isFull ? Colors.red : primaryGreen)),
                                        ],
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Expanded(child: Text(data['titolo'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                                        if (isFull)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                                            child: const Text("COMPLETO", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                          )
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                                            const SizedBox(width: 4),
                                            Text('${data['luogo']} • Ore $timeStr', style: TextStyle(color: Colors.grey[800], fontWeight: FontWeight.w500)),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text('${data['tipo']} • ${data['materia']}', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: LinearProgressIndicator(
                                                value: maxPosti > 0 ? iscritti / maxPosti : 0,
                                                backgroundColor: Colors.grey.shade200,
                                                color: isFull ? Colors.red : Colors.blue,
                                                minHeight: 6,
                                                borderRadius: BorderRadius.circular(3),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                                "$iscritti / $maxPosti (${rimasti > 0 ? rimasti : 0} liberi)",
                                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isFull ? Colors.red : Colors.blue)
                                            ),
                                          ],
                                        )
                                      ],
                                    ),
                                    trailing: IconButton(
                                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                                        tooltip: "Annulla Uscita",
                                        onPressed: () => _confirmDelete(doc.reference)
                                    ),
                                  ),
                                ),
                              );
                            }
                        );
                      },
                    );
                  },
                ),
              ),

              Expanded(
                flex: 1,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.add_location_alt, color: primaryGreen),
                              const SizedBox(width: 8),
                              const Text('Nuova Attività', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 24),

                          TextField(
                              controller: _titleCtrl,
                              decoration: InputDecoration(
                                  labelText: 'Titolo Attività *',
                                  hintText: 'Es. Visita Allevamento',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  filled: true,
                                  fillColor: Colors.grey[50]
                              )
                          ),
                          const SizedBox(height: 16),

                          TextField(
                            controller: _argomentoCtrl,
                            decoration: InputDecoration(
                                labelText: 'Argomento / Tipo Attività',
                                hintText: 'Es. Chirurgia Programmata, Classyfarm...',
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                filled: true,
                                fillColor: Colors.grey[50]
                            ),
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String>(
                                  value: _selectedMateria,
                                  decoration: InputDecoration(labelText: 'Materia', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                                  items: _materie.map((m) => DropdownMenuItem(value: m, child: Text(m, overflow: TextOverflow.ellipsis))).toList(),
                                  onChanged: (v) => setState(() => _selectedMateria = v!),
                                  isExpanded: true,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 1,
                                child: TextField(
                                    controller: _yearsCtrl,
                                    decoration: InputDecoration(labelText: 'Anni (es. 3,4)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)))
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          TextField(
                              controller: _luogoCtrl,
                              decoration: InputDecoration(
                                  labelText: 'Luogo / Indirizzo *',
                                  prefixIcon: const Icon(Icons.map),
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))
                              )
                          ),
                          const SizedBox(height: 16),

                          TextField(
                            controller: _seatsCtrl,
                            decoration: InputDecoration(
                                labelText: 'Max Studenti (Posti)',
                                prefixIcon: const Icon(Icons.people),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                helperText: "Numero massimo di iscrizioni permesse"
                            ),
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          ),
                          const SizedBox(height: 16),

                          InkWell(
                            onTap: _pickDateTime,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text("Data e Ora Incontro", style: TextStyle(fontSize: 12, color: Colors.grey)),
                                      const SizedBox(height: 4),
                                      Text(DateFormat('dd/MM/yyyy HH:mm').format(_selectedDate), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Icon(Icons.calendar_month, color: primaryGreen),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),
                          SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _addUscita,
                                  icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.check, color: Colors.white),
                                  label: Text(_isLoading ? 'PUBBLICAZIONE...' : 'PUBBLICA ATTIVITÀ', style: const TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryGreen,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      elevation: 2
                                  )
                              )
                          )
                        ],
                      ),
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