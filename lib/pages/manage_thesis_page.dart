import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ManageThesisWeb extends StatefulWidget {
  const ManageThesisWeb({super.key});
  @override
  State<ManageThesisWeb> createState() => _ManageThesisWebState();
}

class _ManageThesisWebState extends State<ManageThesisWeb> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _postiCtrl = TextEditingController(text: '1');

  String _selectedMateria = 'Medicina Interna';
  String _selectedSpecie = 'N/A (Tutte/Nessuna)';
  String _selectedTipo = 'Sperimentale';

  bool _isLoading = false;
  final Color primaryGreen = const Color(0xFF008240);

  final List<String> _materie = [
    'Anatomia', 'Fisiologia', 'Etologia', 'Malattie Infettive',
    'Parassitologia', 'Anatomia Patologica', 'Ispezione degli Alimenti',
    'Farmacologia e Tossicologia', 'Medicina Interna', 'Chirurgia',
    'Ostetricia e Ginecologia', 'Genetica', 'Alimentazione', 'Zootecnia', 'Altro'
  ];

  final List<String> _specieList = [
    'N/A (Tutte/Nessuna)', 'Bovino', 'Piccoli Ruminanti', 'Equini',
    'Cane', 'Gatto', 'Animali Esotici', 'Altro'
  ];

  final List<String> _tipiTesi = ['Sperimentale', 'Compilativa'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _postiCtrl.dispose();
    super.dispose();
  }

  Future<void> _addTesi() async {
    final user = FirebaseAuth.instance.currentUser;
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inserisci un titolo per la tesi!'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    int posti = int.tryParse(_postiCtrl.text) ?? 1;
    if (posti < 1) posti = 1;

    try {
      await FirebaseFirestore.instance.collection('public_tesi').add({
        'argomento': _titleCtrl.text.trim(),
        'materia': _selectedMateria,
        'specie': _selectedSpecie == 'N/A (Tutte/Nessuna)' ? null : _selectedSpecie,
        'tipo': _selectedTipo,
        'posti': posti,
        'description': _descCtrl.text.trim(),
        'tutorName': user?.email ?? 'Docente',
        'tutorEmail': user?.email,
        'tutorId': user?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _resetForm();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Proposta di tesi pubblicata!'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _titleCtrl.clear();
    _descCtrl.clear();
    _postiCtrl.text = '1';
    setState(() {
      _selectedSpecie = 'N/A (Tutte/Nessuna)';
      _selectedMateria = 'Medicina Interna';
      _selectedTipo = 'Sperimentale';
    });
  }

  void _confirmDelete(DocumentReference ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Elimina Proposta"),
        content: const Text("Vuoi rimuovere questa proposta? Fallo solo se la tesi è stata assegnata o conclusa."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Annulla")),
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
                Text('Gestione Tesi', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueGrey[800])),
                const SizedBox(height: 8),
                Text('Pubblica e gestisci le disponibilità per i laureandi.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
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
                  stream: FirebaseFirestore.instance.collection('public_tesi').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    if (snapshot.data!.docs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(FontAwesomeIcons.graduationCap, size: 48, color: Colors.grey[300]),
                            const SizedBox(height: 16),
                            Text('Nessuna proposta di tesi attiva.', style: TextStyle(color: Colors.grey[500])),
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

                        String specie = data['specie'] ?? 'Trasversale';
                        String tipo = data['tipo'] ?? 'Sperimentale';
                        int posti = data['posti'] ?? 1;

                        Color tagColor = tipo == 'Sperimentale' ? Colors.blue : Colors.orange;

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ExpansionTile(
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: tagColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Icon(FontAwesomeIcons.bookOpen, color: tagColor, size: 20),
                            ),
                            title: Text(data['argomento'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Row(
                              children: [
                                Text('${data['materia']} • $specie', style: const TextStyle(fontSize: 12)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.people, size: 10, color: Colors.black54),
                                      const SizedBox(width: 4),
                                      Text('$posti posti', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                )
                              ],
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (data['description'] != null && data['description'].isNotEmpty) ...[
                                      const Text("Descrizione:", style: TextStyle(fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text(data['description'], style: const TextStyle(color: Colors.black87)),
                                      const SizedBox(height: 16),
                                    ],
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Chip(
                                            label: Text(tipo),
                                            backgroundColor: tagColor.withOpacity(0.1),
                                            labelStyle: TextStyle(color: tagColor, fontSize: 12, fontWeight: FontWeight.bold)
                                        ),
                                        TextButton.icon(
                                          icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                                          label: const Text("Elimina Proposta", style: TextStyle(color: Colors.red)),
                                          onPressed: () => _confirmDelete(doc.reference),
                                        )
                                      ],
                                    )
                                  ],
                                ),
                              )
                            ],
                          ),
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
                              Icon(Icons.add_circle, color: primaryGreen),
                              const SizedBox(width: 8),
                              const Text('Nuova Proposta', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 24),

                          TextField(
                              controller: _titleCtrl,
                              decoration: InputDecoration(
                                  labelText: 'Titolo / Argomento Tesi *',
                                  hintText: 'Es. Studio retrospettivo su...',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  filled: true,
                                  fillColor: Colors.grey[50]
                              )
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
                                child: DropdownButtonFormField<String>(
                                  value: _selectedSpecie,
                                  decoration: InputDecoration(labelText: 'Specie', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                                  items: _specieList.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                                  onChanged: (v) => setState(() => _selectedSpecie = v!),
                                  isExpanded: true,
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
                                  decoration: InputDecoration(labelText: 'Tipo Tesi', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                                  items: _tipiTesi.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                                  onChanged: (v) => setState(() => _selectedTipo = v!),
                                ),
                              ),
                              const SizedBox(width: 16),
                              SizedBox(
                                width: 100,
                                child: TextField(
                                  controller: _postiCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Posti',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    suffixIcon: const Icon(Icons.people, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),
                          TextField(
                              controller: _descCtrl,
                              decoration: InputDecoration(
                                  labelText: 'Descrizione (Obiettivi, Requisiti)',
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                  alignLabelWithHint: true
                              ),
                              maxLines: 5
                          ),

                          const SizedBox(height: 24),
                          SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _addTesi,
                                  icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.publish, color: Colors.white),
                                  label: Text(_isLoading ? 'PUBBLICAZIONE...' : 'PUBBLICA PROPOSTA', style: const TextStyle(color: Colors.white)),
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