import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class EopRespiratorioPage extends StatefulWidget {
  final String specie; // Utile per eventuali logiche di specie
  final Map<String, dynamic>? initialData;

  const EopRespiratorioPage({super.key, required this.specie, this.initialData});

  @override
  State<EopRespiratorioPage> createState() => _EopRespiratorioPageState();
}

class _EopRespiratorioPageState extends State<EopRespiratorioPage> {
  final _notesController = TextEditingController();

  final Map<String, bool> _findings = {
    // Vie Aeree Superiori
    'Scolo Nasale (Sieroso/Mucoso/Purulento/Ematico)': false,
    'Stridore / Stertore': false,
    'Deformità nasale / facciale': false,
    'Rumori respiratori aumentati (trachea)': false,
    'Tosse (spontanea o indotta)': false,

    // Vie Aeree Inferiori / Polmone
    'Dispnea (Inspiratoria/Espiratoria/Mista)': false,
    'Murmure vescicolare aumentato/ridotto': false,
    'Rumori patologici (Crepitii/Sibili/Rantoli)': false,
    'Percussione anomala (Ottusità/Iperchiaro)': false,
    'Cianosi': false,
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
      appBar: AppBar(
        title: const Text('EOP Respiratorio'),
        backgroundColor: const Color(0xFF008240),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(FontAwesomeIcons.lungs, size: 60, color: Colors.blueGrey),
                const SizedBox(height: 24),
                const Text('Esame Apparato Respiratorio', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
                const SizedBox(height: 8),
                const Text('Spunta i reperti anomali riscontrati durante la visita.', style: TextStyle(color: Colors.grey)),
                const Divider(height: 32),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: _findings.keys.map((key) {
                      return Column(
                        children: [
                          CheckboxListTile(
                            title: Text(key, style: const TextStyle(fontSize: 15)),
                            value: _findings[key],
                            activeColor: const Color(0xFF008240),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (val) => setState(() => _findings[key] = val ?? false),
                          ),
                          if (key != _findings.keys.last) const Divider(height: 1, indent: 50),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 32),
                const Text('Dettagli e Auscultazione', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF008240))),
                const SizedBox(height: 16),

                TextField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    hintText: 'Descrivi tipo di respiro (addominale, discordante...), localizzazione dei rumori (apici, basi), caratteristiche della tosse...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 6,
                ),

                const SizedBox(height: 40),

                SizedBox(
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: _saveAndReturn,
                    icon: const Icon(Icons.check),
                    label: const Text('SALVA E TORNA AL MENU', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF008240),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}