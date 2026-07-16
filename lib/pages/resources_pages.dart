import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'my_library_page.dart'; // Aggiunto per connettere l'Hub Personale

// =============================================================================
// HUB PRINCIPALE DELLE RISORSE CLINICHE
// =============================================================================
class ResourcesPage extends StatelessWidget {
  const ResourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final Color primaryGreen = const Color(0xFF008240); // Colore istituzionale aggiornato

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Risorse Didattiche e Cliniche"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    "Strumenti di Supporto Rapido",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))
                ),
                const SizedBox(height: 6),
                const Text(
                    "Seleziona uno strumento medico per supportare le attività di reparto e di studio.",
                    style: TextStyle(color: Colors.grey, fontSize: 13)
                ),
                const Divider(height: 24),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: screenWidth > 900 ? 3 : (screenWidth > 600 ? 2 : 1),
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.4,
                    children: [
                      // La Mia Biblioteca Aggiunta qui
                      _buildHubCard(
                        context,
                        title: "La Mia Biblioteca",
                        subtitle: "Accedi al tuo archivio personale con appunti, PDF e link utili salvati.",
                        icon: FontAwesomeIcons.bookOpenReader,
                        color: Colors.amber.shade700,
                        page: const MyLibraryPage(),
                      ),
                      _buildHubCard(
                        context,
                        title: "Glossario Esami Lab",
                        subtitle: "Valori di riferimento e interpretazione dei profili biochimici per Cane, Gatto, Cavallo e Bovino.",
                        icon: FontAwesomeIcons.vials,
                        color: primaryGreen,
                        page: const GlossaryPage(),
                      ),
                      _buildHubCard(
                        context,
                        title: "Consulente Sintomi",
                        subtitle: "Esegui ricerche rapide per sintomi clinici e accedi alla diagnostica differenziale integrata.",
                        icon: FontAwesomeIcons.stethoscope,
                        color: Colors.blue.shade700,
                        page: const SymptomCheckerPage(),
                      ),
                      _buildHubCard(
                        context,
                        title: "Parametri Fisiologici",
                        subtitle: "Visualizza i parametri vitali di base (FC, FR, Temp, TRC) divisi per specie animale.",
                        icon: FontAwesomeIcons.heartPulse,
                        color: Colors.red.shade700,
                        page: const PhysicalExamPage(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHubCard(BuildContext context, {required String title, required String subtitle, required IconData icon, required Color color, required Widget page}) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      color: Colors.white,
      child: InkWell(
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => page));
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: FaIcon(icon, color: color, size: 20),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
                  const SizedBox(height: 4),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 1. GLOSSARIO ESAMI DI LABORATORIO
// =============================================================================
class GlossaryPage extends StatefulWidget {
  const GlossaryPage({super.key});

  @override
  State<GlossaryPage> createState() => _GlossaryPageState();
}

class _GlossaryPageState extends State<GlossaryPage> {
  final List<Map<String, dynamic>> _labData = [
    {
      'name': 'Acidi Biliari (BA)',
      'unit': 'µmol/L',
      'profile': 'Epatico (Funzionalità)',
      'increase': 'Insuff. epatica, Shunt porto-sistemico, Colestasi',
      'decrease': 'Nessun sign. clinico',
      'ranges': {
        'Cane': '< 5 (digiuno) / < 15 (post-prandiale)',
        'Gatto': '< 5 (digiuno) / < 15 (post-prandiale)',
        'Cavallo': '< 20',
        'Bovino': '< 20'
      }
    },
    {
      'name': 'Albumina (ALB)',
      'unit': 'g/dL',
      'profile': 'Renale/Epatico/Intestinale',
      'increase': 'Disidratazione severa',
      'decrease': 'Insuff. epatica, Nefropatia prot. dispers., Enteropatia prot. dispers. (PLE), Emorragie',
      'ranges': {
        'Cane': '2.6 - 4.0',
        'Gatto': '2.8 - 3.9',
        'Cavallo': '2.6 - 3.7',
        'Bovino': '2.7 - 3.8'
      }
    },
    {
      'name': 'Bilirubina Totale (TBIL)',
      'unit': 'mg/dL',
      'profile': 'Epatico',
      'increase': 'Colestasi, Emolisi intra/extravascolare, Insuff. epatica',
      'decrease': 'Nessun sign. clinico',
      'ranges': {
        'Cane': '0.1 - 0.5',
        'Gatto': '0.1 - 0.4',
        'Cavallo': '0.5 - 2.0 (Normale ittero da digiuno)',
        'Bovino': '0.01 - 0.5'
      }
    },
    {
      'name': 'Fosfatasi Alcalina (ALP / ALKP)',
      'unit': 'U/L',
      'profile': 'Epatico (Colestasi)',
      'increase': 'Colestasi, Corticosteroidi (solo cane), Accrescimento osseo (giovani), Neoplasie ossee',
      'decrease': 'Nessun sign. clinico',
      'ranges': {
        'Cane': '20 - 150',
        'Gatto': '10 - 90 (Metivita breve: lievi aumenti sono molto gravi)',
        'Cavallo': '140 - 250',
        'Bovino': '20 - 120'
      }
    },
    {
      'name': 'Calcio (Ca)',
      'unit': 'mg/dL',
      'profile': 'Metabolico/Osseo',
      'increase': 'Neoplasie (Linfoma, Anal Sac), Iperparatiroidismo primario, Insuff. renale (cavallo), Intoss. vit. D',
      'decrease': 'Ipoalbuminemia, Eclampsia/Febbre da latte, Pancreatite, Insuff. renale (cane/gatto)',
      'ranges': {
        'Cane': '9.0 - 11.5',
        'Gatto': '8.0 - 10.5',
        'Cavallo': '11.0 - 13.0',
        'Bovino': '8.5 - 10.5'
      }
    },
  ];

  String _searchQuery = '';
  String _selectedProfile = 'Tutti';
  final List<String> _profiles = ['Tutti', 'Epatico', 'Epatico (Colestasi)', 'Epatico (Funzionalità)', 'Renale', 'Renale/Epatico/Intestinale', 'Metabolico/Osseo'];
  final Color primaryGreen = const Color(0xFF008240);

  @override
  Widget build(BuildContext context) {
    final filteredData = _labData.where((item) {
      final matchesQuery = item['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesProfile = _selectedProfile == 'Tutti' || item['profile'].toString().contains(_selectedProfile);
      return matchesQuery && matchesProfile;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Glossario Esami di Laboratorio'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                      labelText: 'Cerca analita (es. Albumina, ALP)',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: _profiles.map((p) => Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(p),
                      selected: _selectedProfile == p,
                      onSelected: (val) => setState(() => _selectedProfile = p),
                      selectedColor: primaryGreen.withOpacity(0.2),
                    ),
                  )).toList(),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredData.length,
                  itemBuilder: (context, index) {
                    final item = filteredData[index];
                    return Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                      child: ExpansionTile(
                        title: Text(item['name'], style: TextStyle(fontWeight: FontWeight.bold, color: primaryGreen)),
                        subtitle: Text("Profilo: ${item['profile']} | Unità: ${item['unit']}"),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text("Valori di Riferimento:", style: TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 4),
                                ...(item['ranges'] as Map<String, String>).entries.map((e) => Text("• ${e.key}: ${e.value}")),
                                const SizedBox(height: 16),
                                const Text("Cause di Aumento (↑):", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                                const SizedBox(height: 4),
                                Text(item['increase']),
                                const SizedBox(height: 16),
                                const Text("Cause di Diminuzione (↓):", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                const SizedBox(height: 4),
                                Text(item['decrease']),
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 2. SYMPTOM CHECKER / DIAGNOSTICA DIFFERENZIALE
// =============================================================================
class SymptomCheckerPage extends StatefulWidget {
  const SymptomCheckerPage({super.key});

  @override
  State<SymptomCheckerPage> createState() => _SymptomCheckerPageState();
}

class _SymptomCheckerPageState extends State<SymptomCheckerPage> {
  final Map<String, List<String>> _symptomsDb = {
    'Vomito Acuto': ['Gastroenterite dietetica/infettiva', 'Corpo estraneo ostruttivo', 'Pancreatite acuta', 'Insufficienza renale acuta', 'Epatopatia acuta', 'Morbo di Addison (Ipocorticosurrenalismo)'],
    'Vomito Cronico': ['IBD (Inflammatory Bowel Disease)', 'Allergia/Intolleranza alimentare', 'Neoplasia gastrointestinale', 'Insufficienza renale cronica', 'Ipertiroidismo (Gatto)', 'Epatopatia cronica'],
    'Diarrea Acuta': ['Parassitosi intestinale (Giardia, Ascaridi)', 'Infezione virale (Parvovirus, Coronavirus)', 'Indiscrezione dietetica', 'Tossicosi'],
    'Diarrea Cronica (Piccolo Intestino)': ['EPI (Insufficienza Pancreatica Esocrina)', 'IBD', 'Linfoma alimentare', 'Parassitosi cronica'],
    'Diarrea Cronica (Grosso Intestino)': ['Colite responsiva alla fibra', 'Trichuriasi / Ancilostomiasi', 'Colite ulcerosa', 'Neoplasia del colon'],
    'Poliuria/Polidipsia (PU/PD)': ['Diabete Mellito', 'Insufficienza Renale Cronica', 'Iperadrenocorticismo (Cushing)', 'Piometra (se cagna intera)', 'Ipercalcemia', 'Ipertiroidismo (Gatto)', 'Epatopatia'],
    'Zoppia Anteriore (Cavallo)': ['Laminite', 'Sindrome Navicolare', 'Artrite interfalangea', 'Frattura falangea/metacarpale', 'Tendinite flessore digitale profondo'],
    'Zoppia Posteriore (Cavallo)': ['Spavin osseo (Artrite tarso-metatarsica)', 'Desmite del legamento sospensore', 'Fissazione superiore della patella', 'Osteocondrosi (OCD) del garretto/grassella'],
    'Colica (Cavallo) - Segni Lievi': ['Costipazione del grosso colon', 'Spasmo intestinale', 'Ulcere gastriche'],
    'Colica (Cavallo) - Segni Severi': ['Volvolo del grosso colon', 'Dislocazione dell\'intestino', 'Enterite prossimale', 'Rottura gastrica/intestinale'],
    'Calo di Produzione (Bovino)': ['Mastite clinica/subclinica', 'Chetosi', 'Dislocazione dell\'abomaso', 'Zoppia', 'Metrite puerperale', 'Acidosi ruminale subacuta (SARA)'],
    'Zoppia (Bovino)': ['Dermatite digitale (Malattia di Mortellaro)', 'Ulcera solare', 'Pododermatite asettica (Laminite)', 'Flemmone interdigitale (Pedere)'],
    'Crisi Convulsive': ['Epilessia idiopatica', 'Ipoglicemia', 'Intossicazione (es. metaldeide, organofosforici)', 'Tumore cerebrale', 'Encefalite virale/batterica', 'Shunt porto-sistemico (Encefalopatia epatica)'],
    'Alopecia non pruriginosa': ['Ipotiroidismo', 'Iperadrenocorticismo (Cushing)', 'Alopecia X', 'Displasia follicolare'],
    'Prurito Severo': ['DAP (Dermatite Allergica da Pulci)', 'Rogna Sarcoptica', 'Dermatite Atopica', 'Reazione avversa al cibo (Allergia alimentare)', 'Piodermite secondaria'],
  };

  String _searchQuery = '';
  final List<String> _selectedSymptoms = [];
  final Color primaryGreen = const Color(0xFF008240);

  List<String> get _filteredSymptoms {
    if (_searchQuery.isEmpty) return _symptomsDb.keys.toList();
    return _symptomsDb.keys.where((s) => s.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Consulente Sintomi'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  decoration: InputDecoration(
                      labelText: 'Cerca Sintomo (es. Vomito, Zoppia, PU/PD)',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.white
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
              if (_selectedSymptoms.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Wrap(
                    spacing: 8,
                    children: _selectedSymptoms.map((s) => Chip(
                      label: Text(s),
                      onDeleted: () => setState(() => _selectedSymptoms.remove(s)),
                      deleteIcon: const Icon(Icons.close, size: 18),
                      backgroundColor: primaryGreen.withOpacity(0.2),
                    )).toList(),
                  ),
                ),
              const Divider(),
              Expanded(
                child: ListView.builder(
                  itemCount: _filteredSymptoms.length,
                  itemBuilder: (context, index) {
                    final symptom = _filteredSymptoms[index];
                    return ListTile(
                      title: Text(symptom, style: const TextStyle(fontWeight: FontWeight.bold)),
                      trailing: Icon(Icons.add_circle_outline, color: primaryGreen),
                      onTap: () {
                        if (!_selectedSymptoms.contains(symptom)) {
                          setState(() => _selectedSymptoms.add(symptom));
                        }
                      },
                    );
                  },
                ),
              ),
              if (_selectedSymptoms.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: Colors.grey.shade300)),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text("Diagnosi Differenziali Suggerite:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: primaryGreen)),
                      const SizedBox(height: 16),
                      ..._generateDifferentials(),
                    ],
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _generateDifferentials() {
    Set<String> allDiffs = {};
    for (var s in _selectedSymptoms) {
      allDiffs.addAll(_symptomsDb[s] ?? []);
    }
    return allDiffs.map((d) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_box_outline_blank, size: 20, color: primaryGreen),
          const SizedBox(width: 12),
          Expanded(child: Text(d, style: const TextStyle(fontSize: 15))),
        ],
      ),
    )).toList();
  }
}

// =============================================================================
// 3. ESAME OBIETTIVO GENERALE E PARAMETRI FISIOLOGICI
// =============================================================================
class PhysicalExamPage extends StatefulWidget {
  const PhysicalExamPage({super.key});

  @override
  State<PhysicalExamPage> createState() => _PhysicalExamPageState();
}

class _PhysicalExamPageState extends State<PhysicalExamPage> {
  final Map<String, Map<String, String>> _speciesVitals = {
    'Cane': {'Temperatura': '37.5 - 39.2 °C', 'Freq. Cardiaca': '70 - 120 bpm (Fino a 160 nei cuccioli)', 'Freq. Respiratoria': '10 - 30 atti/min', 'TRC': '< 2 secondi'},
    'Gatto': {'Temperatura': '37.8 - 39.5 °C', 'Freq. Cardiaca': '120 - 220 bpm', 'Freq. Respiratoria': '20 - 30 atti/min', 'TRC': '< 2 secondi'},
    'Cavallo': {'Temperatura': '37.5 - 38.5 °C', 'Freq. Cardiaca': '28 - 44 bpm', 'Freq. Respiratoria': '8 - 16 atti/min', 'TRC': '< 2 secondi'},
    'Bovino': {'Temperatura': '38.0 - 39.5 °C', 'Freq. Cardiaca': '60 - 80 bpm', 'Freq. Respiratoria': '15 - 30 atti/min', 'Movimenti Ruminali': '1-3 contrazioni / minuto'},
    'Suino': {'Temperatura': '38.5 - 39.5 °C', 'Freq. Cardiaca': '60 - 90 bpm', 'Freq. Respiratoria': '10 - 20 atti/min', 'TRC': 'N/D'},
  };

  final Map<String, IconData> _speciesIcons = {
    'Cane': FontAwesomeIcons.dog,
    'Gatto': FontAwesomeIcons.cat,
    'Cavallo': FontAwesomeIcons.horse,
    'Bovino': FontAwesomeIcons.cow,
    'Suino': FontAwesomeIcons.piggyBank,
  };

  String _selectedSpecies = 'Cane';
  final Color primaryGreen = const Color(0xFF008240);

  @override
  Widget build(BuildContext context) {
    final vitals = _speciesVitals[_selectedSpecies]!;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Parametri Fisiologici Base'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: ListView(
            padding: const EdgeInsets.all(24.0),
            children: [
              DropdownButtonFormField<String>(
                value: _selectedSpecies,
                decoration: InputDecoration(
                    labelText: 'Seleziona Specie Animale',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.white
                ),
                items: _speciesIcons.keys.map((s) => DropdownMenuItem(value: s, child: Row(children: [FaIcon(_speciesIcons[s], color: primaryGreen, size: 20), const SizedBox(width: 10), Text(s, style: const TextStyle(fontWeight: FontWeight.bold))]))).toList(),
                onChanged: (v) => setState(() => _selectedSpecies = v!),
              ),
              const SizedBox(height: 32),
              Text('Parametri Vitali Fisiologici', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: primaryGreen)),
              const SizedBox(height: 16),
              ...vitals.entries.map((e) => Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: ListTile(
                      title: Text(e.key, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      trailing: Text(e.value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryGreen))
                  ),
                ),
              )).toList(),
            ],
          ),
        ),
      ),
    );
  }
}