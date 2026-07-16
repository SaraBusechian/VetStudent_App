import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class ClassyfarmPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const ClassyfarmPage({super.key, this.initialData});

  @override
  State<ClassyfarmPage> createState() => _ClassyfarmPageState();
}

class _ClassyfarmPageState extends State<ClassyfarmPage> {
  final _formKey = GlobalKey<FormState>();

  String? _indirizzoProduttivo;
  String? _tipologiaAllevamento;

  final Map<String, String?> _valutazioni = {
    'Management Aziendale': null,
    'Strutture e Locali': null,
    'Biosecurity (Pest Control)': null,
    'Gestione Farmaco': null,
    'Benessere Animale (Animal Based)': null,
  };

  final List<String> _giudizi = ['Ottimale', 'Migliorabile', 'Insufficiente', 'Non Valutabile'];
  final List<String> _indirizzi = ['Latte', 'Carne', 'Misto'];
  final List<String> _tipologieBovini = ['Stabulazione Libera', 'Stabulazione Fissa', 'Pascolo'];

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _indirizzoProduttivo = widget.initialData!['indirizzoProduttivo'];
      _tipologiaAllevamento = widget.initialData!['tipologiaAllevamento'];

      if (widget.initialData!['valutazioni'] != null) {
        Map<String, dynamic> savedVals = widget.initialData!['valutazioni'];
        savedVals.forEach((key, value) {
          if (_valutazioni.containsKey(key)) {
            _valutazioni[key] = value as String?;
          }
        });
      }
    }
  }

  void _saveAndExit() {
    if (_formKey.currentState!.validate()) {
      Map<String, dynamic> resultData = {
        'indirizzoProduttivo': _indirizzoProduttivo,
        'tipologiaAllevamento': _tipologiaAllevamento,
        'valutazioni': _valutazioni,
        'completed': true,
      };
      Navigator.pop(context, resultData);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Compila tutti i campi obbligatori prima di salvare.'), backgroundColor: Colors.orange));
    }
  }

  Future<void> _launchClassyfarmWeb() async {
    final Uri url = Uri.parse('https://www.classyfarm.it/');
    if (!await launchUrl(url)) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossibile aprire il sito Classyfarm')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Valutazione Classyfarm'),
        backgroundColor: Colors.green.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _launchClassyfarmWeb,
            tooltip: 'Sito Ufficiale',
          )
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0), // Aumentato il padding per allinearlo al resto dell'app
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader('Dati Allevamento'),
                  DropdownButtonFormField<String>(
                    value: _indirizzoProduttivo,
                    decoration: const InputDecoration(labelText: 'Indirizzo Produttivo *', border: OutlineInputBorder()),
                    items: _indirizzi.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => _indirizzoProduttivo = v),
                    validator: (v) => v == null ? 'Richiesto' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _tipologiaAllevamento,
                    decoration: const InputDecoration(labelText: 'Tipologia *', border: OutlineInputBorder()),
                    items: _tipologieBovini.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                    onChanged: (v) => setState(() => _tipologiaAllevamento = v),
                    validator: (v) => v == null ? 'Richiesto' : null,
                  ),

                  const SizedBox(height: 16),
                  _buildHeader('Checklist Aree di Valutazione'),
                  const Text("Assegna un giudizio per ogni macro-area osservata.", style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),

                  ..._valutazioni.keys.map((area) {
                    return _buildSectionCard(area, _valutazioni[area], (val) => setState(() => _valutazioni[area] = val), Icons.assignment);
                  }),

                  const SizedBox(height: 40),
                  SizedBox(
                    height: 55, // Altezza uniforme dei bottoni
                    child: ElevatedButton.icon(
                      onPressed: _saveAndExit,
                      icon: const Icon(Icons.check_circle),
                      label: const Text('SALVA VALUTAZIONE', style: TextStyle(fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade800,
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
      ),
    );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 16),
      child: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.green.shade900)),
    );
  }

  Widget _buildSectionCard(String title, String? value, ValueChanged<String?> onChanged, IconData icon) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.green.shade700, size: 24),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: DropdownButtonFormField<String>(
              value: value,
              isExpanded: true,
              decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
              hint: const Text('Seleziona esito...'),
              items: _giudizi.map((s) => DropdownMenuItem(value: s, child: _buildGiudizioText(s))).toList(),
              onChanged: onChanged,
              validator: (v) => v == null ? 'Richiesto' : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGiudizioText(String giudizio) {
    Color color;
    switch(giudizio) {
      case 'Ottimale': color = Colors.green.shade700; break;
      case 'Migliorabile': color = Colors.orange.shade700; break;
      case 'Insufficiente': color = Colors.red.shade700; break;
      default: color = Colors.grey.shade700;
    }
    return Text(giudizio, style: TextStyle(color: color, fontWeight: FontWeight.bold));
  }
}