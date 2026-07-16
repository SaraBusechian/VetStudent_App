import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class InterventoPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const InterventoPage({super.key, this.initialData});

  @override
  State<InterventoPage> createState() => _InterventoPageState();
}

class _InterventoPageState extends State<InterventoPage> {
  final _numAnimaliCtrl = TextEditingController();
  final _gruppiCtrl = TextEditingController();
  final _bcsCtrl = TextEditingController();
  final _terapieCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  // IL VERDE UFFICIALE DI TOR VERGATA
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void initState() {
    super.initState();
    // Recupero e precompilazione in caso di modifica o caricamento bozza
    if (widget.initialData != null) {
      _numAnimaliCtrl.text = widget.initialData!['numAnimali'] ?? '';
      _gruppiCtrl.text = widget.initialData!['gruppi'] ?? '';
      _bcsCtrl.text = widget.initialData!['bcsMandria'] ?? '';
      _terapieCtrl.text = widget.initialData!['terapie'] ?? '';
      _noteCtrl.text = widget.initialData!['note'] ?? '';
    }
  }

  @override
  void dispose() {
    _numAnimaliCtrl.dispose();
    _gruppiCtrl.dispose();
    _bcsCtrl.dispose();
    _terapieCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _saveAndReturn() {
    Map<String, dynamic> result = {
      'numAnimali': _numAnimaliCtrl.text.trim(),
      'gruppi': _gruppiCtrl.text.trim(),
      'bcsMandria': _bcsCtrl.text.trim(),
      'terapie': _terapieCtrl.text.trim(),
      'note': _noteCtrl.text.trim(),
    };
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dettagli Intervento'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(FontAwesomeIcons.syringe, size: 60, color: Colors.blueAccent),
                const SizedBox(height: 24),
                Text(
                    'Profilassi / Terapia di Massa',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: primaryGreen)
                ),
                const SizedBox(height: 8),
                const Text(
                  'Compila i dettagli dell\'intervento di gruppo.',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const Divider(height: 32),

                _buildTextField(
                    controller: _numAnimaliCtrl,
                    label: 'Numero Animali Trattati',
                    keyboardType: TextInputType.number,
                    icon: Icons.numbers
                ),
                const SizedBox(height: 16),
                _buildTextField(
                    controller: _gruppiCtrl,
                    label: 'Gruppi Coinvolti (es. Manze, Vitelli)',
                    icon: Icons.groups
                ),
                const SizedBox(height: 16),
                _buildTextField(
                    controller: _bcsCtrl,
                    label: 'BCS Medio Mandria',
                    icon: Icons.monitor_weight_outlined
                ),
                const SizedBox(height: 16),
                _buildTextField(
                    controller: _terapieCtrl,
                    label: 'Farmaci / Vaccini Utilizzati',
                    maxLines: 4,
                    icon: Icons.vaccines
                ),
                const SizedBox(height: 16),
                _buildTextField(
                    controller: _noteCtrl,
                    label: 'Note Operative / Eventi Avversi',
                    maxLines: 4,
                    icon: Icons.note_alt_outlined
                ),

                const SizedBox(height: 40),
                SizedBox(
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: _saveAndReturn,
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA DATI INTERVENTO', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16)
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

  Widget _buildTextField({required TextEditingController controller, required String label, IconData? icon, TextInputType? keyboardType, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null ? Icon(icon, color: Colors.grey) : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
        alignLabelWithHint: maxLines > 1,
      ),
      keyboardType: keyboardType,
      maxLines: maxLines,
    );
  }
}