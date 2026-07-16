import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ManageOsceWeb extends StatefulWidget {
  const ManageOsceWeb({super.key});

  @override
  State<ManageOsceWeb> createState() => _ManageOsceWebState();
}

class _ManageOsceWebState extends State<ManageOsceWeb> {
  // Controller per i metadati della scheda
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  // Lista dinamica dei passaggi (Step)
  final List<OsceStepController> _steps = [];

  bool _isLoading = false;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    _addNewStep(); // Aggiunge subito un primo step vuoto
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    for (var s in _steps) {
      s.dispose();
    }
    super.dispose();
  }

  void _addNewStep() {
    setState(() {
      _steps.add(OsceStepController());
    });
  }

  void _removeStep(int index) {
    if (_steps.length > 1) {
      setState(() {
        _steps[index].dispose();
        _steps.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('La scheda deve avere almeno un passaggio.')));
    }
  }

  void _clearForm() {
    _titleCtrl.clear();
    _descCtrl.clear();
    for (var s in _steps) {
      s.dispose();
    }
    setState(() {
      _steps.clear();
      _addNewStep();
    });
  }

  // Calcolo dinamico del punteggio totale
  int get _currentTotalScore {
    int total = 0;
    for (var s in _steps) {
      total += int.tryParse(s.scoreCtrl.text) ?? 0;
    }
    return total;
  }

  Future<void> _saveTemplate() async {
    if (_titleCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Inserisci il titolo della stazione OSCE!", style: TextStyle(color: Colors.white)), backgroundColor: Colors.orange));
      return;
    }

    setState(() => _isLoading = true);
    final user = FirebaseAuth.instance.currentUser;

    try {
      // Converte i controller in una lista di mappe per Firestore
      List<Map<String, dynamic>> stepData = _steps.map((s) {
        return {
          'description': s.descCtrl.text.trim(),
          'maxScore': int.tryParse(s.scoreCtrl.text) ?? 1,
        };
      }).where((s) => s['description'] != null && s['description'].toString().isNotEmpty).toList();

      if (stepData.isEmpty) {
        throw Exception("Inserisci almeno un passaggio di valutazione con una descrizione valida.");
      }

      int totalScore = stepData.fold(0, (sum, item) => sum + (item['maxScore'] as int));

      await FirebaseFirestore.instance.collection('osce_templates').add({
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'steps': stepData,
        'totalMaxScore': totalScore,
        'authorId': user?.uid,
        'authorName': user?.email ?? 'Docente',
        'createdAt': FieldValue.serverTimestamp(),
      });

      _clearForm();

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Scheda OSCE creata con successo!"), backgroundColor: Colors.green));

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Errore: $e"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _confirmDelete(DocumentReference ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(children: [Icon(Icons.warning, color: Colors.red), SizedBox(width: 8), Text("Elimina Scheda")]),
        content: const Text("Sei sicuro di voler eliminare questa stazione OSCE? L'azione è irreversibile."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Annulla")),
          ElevatedButton(
            onPressed: () { ref.delete(); Navigator.pop(ctx); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text("Elimina"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- HEADER ---
        const Text('Costruttore Schede OSCE', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
        const SizedBox(height: 8),
        Text('Crea checklist di valutazione standardizzate per gli esami pratici.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
        const SizedBox(height: 32),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- COLONNA SX: ARCHIVIO STAZIONI ---
              Expanded(
                flex: 1,
                child: Container(
                  padding: const EdgeInsets.only(right: 24),
                  decoration: BoxDecoration(border: Border(right: BorderSide(color: Colors.grey.shade300))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.folder_copy, color: Colors.blueGrey),
                          SizedBox(width: 8),
                          Text("Archivio Stazioni", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('osce_templates').orderBy('createdAt', descending: true).snapshots(),
                          builder: (context, snapshot) {
                            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                            if (snapshot.data!.docs.isEmpty) return const Center(child: Text("Nessuna scheda presente."));

                            return ListView.separated(
                              itemCount: snapshot.data!.docs.length,
                              separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                              itemBuilder: (context, index) {
                                var doc = snapshot.data!.docs[index];
                                var data = doc.data() as Map<String, dynamic>;
                                return Card(
                                  elevation: 0,
                                  color: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(16),
                                    leading: CircleAvatar(
                                      backgroundColor: primaryGreen.withOpacity(0.1),
                                      child: Icon(FontAwesomeIcons.clipboardCheck, size: 16, color: primaryGreen),
                                    ),
                                    title: Text(data['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text("${(data['steps'] as List).length} passaggi • Max: ${data['totalMaxScore']} pt"),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      tooltip: 'Elimina Scheda',
                                      onPressed: () => _confirmDelete(doc.reference),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      )
                    ],
                  ),
                ),
              ),

              // --- COLONNA DX: EDITOR NUOVA SCHEDA ---
              Expanded(
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(FontAwesomeIcons.penToSquare, color: primaryGreen),
                                  const SizedBox(width: 12),
                                  const Text("Nuova Scheda Valutazione", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              TextButton.icon(
                                  onPressed: _clearForm,
                                  icon: const Icon(Icons.refresh, color: Colors.grey),
                                  label: const Text('Svuota Form', style: TextStyle(color: Colors.grey))
                              )
                            ],
                          ),
                          const Divider(height: 32),

                          // Dati Generali
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _titleCtrl,
                                  decoration: InputDecoration(
                                      labelText: "Titolo Stazione *",
                                      hintText: "es. Inserimento Catetere Venoso",
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      filled: true,
                                      fillColor: Colors.grey[50]
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _descCtrl,
                                  decoration: InputDecoration(
                                      labelText: "Descrizione / Istruzioni (opzionale)",
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                      filled: true,
                                      fillColor: Colors.grey[50]
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),

                          // Header Lista Dinamica Passaggi
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Checklist di Valutazione:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(color: primaryGreen.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                child: Text("Punteggio Max Totale: $_currentTotalScore", style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
                              )
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Lista Dinamica Passaggi
                          Expanded(
                            child: ListView.builder(
                              itemCount: _steps.length,
                              itemBuilder: (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 12.0),
                                        child: CircleAvatar(
                                          radius: 12,
                                          backgroundColor: Colors.blueGrey.shade100,
                                          child: Text("${index + 1}", style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: TextField(
                                          controller: _steps[index].descCtrl,
                                          decoration: InputDecoration(
                                            hintText: "Descrivi l'azione che lo studente deve compiere...",
                                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                          ),
                                          maxLines: 2,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      SizedBox(
                                        width: 100,
                                        child: TextField(
                                          controller: _steps[index].scoreCtrl,
                                          decoration: InputDecoration(
                                              labelText: "Punti",
                                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                              prefixIcon: const Icon(Icons.star_border, size: 18)
                                          ),
                                          keyboardType: TextInputType.number,
                                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                          onChanged: (val) => setState(() {}), // Aggiorna il totale dinamico
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: IconButton(
                                          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
                                          tooltip: "Rimuovi passaggio",
                                          onPressed: () => _removeStep(index),
                                        ),
                                      )
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 16),
                          Row(
                            children: [
                              OutlinedButton.icon(
                                onPressed: _addNewStep,
                                icon: const Icon(Icons.add),
                                label: const Text("AGGIUNGI PASSAGGIO"),
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: primaryGreen,
                                    side: BorderSide(color: primaryGreen),
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)
                                ),
                              ),
                              const Spacer(),
                              ElevatedButton.icon(
                                onPressed: _isLoading ? null : _saveTemplate,
                                icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.save, color: Colors.white),
                                label: Text(_isLoading ? "SALVATAGGIO..." : "SALVA SCHEDA OSCE", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryGreen,
                                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))
                                ),
                              )
                            ],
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

// Classe di supporto per gestire i controller di ogni riga
class OsceStepController {
  final TextEditingController descCtrl = TextEditingController();
  final TextEditingController scoreCtrl = TextEditingController(text: '1');

  void dispose() {
    descCtrl.dispose();
    scoreCtrl.dispose();
  }
}