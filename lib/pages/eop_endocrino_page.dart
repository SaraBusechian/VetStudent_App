import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class EopEndocrinoPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const EopEndocrinoPage({super.key, this.initialData});

  @override
  State<EopEndocrinoPage> createState() => _EopEndocrinoPageState();
}

class _EopEndocrinoPageState extends State<EopEndocrinoPage> {
  final _notesController = TextEditingController();

  final Map<String, bool> _findings = {
    'Poliuria / Polidipsia (PU/PD)': false,
    'Polifagia': false,
    'Alopecia endocrina (bilaterale, non pruriginosa)': false,
    'Addome a botte (Cushing)': false,
    'Mantello irsuto / Ipertricosi (Cushing equino)': false,
    'Cuscinetti di grasso anomali (EMS Equino)': false,
    'Tiroide palpabile/aumentata': false,
    'Sintomi neurologici associati': false,
  };

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _notesController.text = widget.initialData!['notes'] ?? '';
      if (widget.initialData!['findings'] != null) {
        Map<String, dynamic> savedFindings = widget.initialData!['findings'];
        savedFindings.forEach((key, value) {
          if (_findings.containsKey(key)) {
            _findings[key] = value == true;
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _saveAndReturn() {
    Map<String, dynamic> result = {
      'findings': _findings,
      'notes': _notesController.text.trim(),
    };
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('EOP Endocrino/Metabolico'), backgroundColor: const Color(0xFF008240), foregroundColor: Colors.white),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(FontAwesomeIcons.syringe, size: 60, color: Colors.purple),
                const SizedBox(height: 24),
                const Text('Checklist Segni Endocrini e Metabolici', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
                const SizedBox(height: 8),
                const Text('Spunta i reperti anomali riscontrati durante la visita.', style: TextStyle(color: Colors.grey)),
                const Divider(height: 32),
                Container(
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    children: _findings.keys.map((key) => Column(children: [CheckboxListTile(title: Text(key, style: const TextStyle(fontSize: 15)), value: _findings[key], activeColor: const Color(0xFF008240), controlAffinity: ListTileControlAffinity.leading, onChanged: (val) => setState(() => _findings[key] = val ?? false)), if (key != _findings.keys.last) const Divider(height: 1, indent: 50)])).toList(),
                  ),
                ),
                const SizedBox(height: 32),
                const Text('Dettagli e Note', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
                const SizedBox(height: 16),
                TextField(controller: _notesController, decoration: const InputDecoration(hintText: 'Dettagli su obesità/BCS, mantello, tiroide...', border: OutlineInputBorder(), alignLabelWithHint: true), maxLines: 6),
                const SizedBox(height: 40),
                SizedBox(height: 55, child: ElevatedButton.icon(onPressed: _saveAndReturn, icon: const Icon(Icons.save), label: const Text('SALVA REPERTI E TORNA AL MENU', style: TextStyle(fontWeight: FontWeight.bold)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008240), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}