import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart';
import 'dart:math';

// Enum per definire le formulazioni
enum DrugFormulation { injectableLiquid, tablet, oralLiquid, granulePowder }

// Pagina Lista Calcolatori
class CalculatorsListPage extends StatelessWidget {
  const CalculatorsListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calcolatori Clinici'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildCalculatorItem(
            context,
            icon: FontAwesomeIcons.pills,
            title: 'Calcolo Dosaggio Farmaco',
            subtitle: 'Dose (mg), Volume (mL), Compresse, Unità',
            page: const DosageCalculatorPage(),
          ),
          _buildCalculatorItem(
            context,
            icon: FontAwesomeIcons.droplet,
            title: 'Calcolo Fluidoterapia',
            subtitle: 'Mantenimento, deficit, velocità, trasfusioni',
            page: const FluidTherapyCalculatorPage(),
          ),
          _buildCalculatorItem(
            context,
            icon: FontAwesomeIcons.vial,
            title: 'Test Metabolici & Funzionali',
            subtitle: 'EMS (RISQI/MIRG), Curve assorbimento',
            page: const MetabolicCalculatorsPage(),
          ),
          _buildCalculatorItem(
            context,
            icon: FontAwesomeIcons.rightLeft,
            title: 'Convertitori Universali',
            subtitle: 'Soluzioni %, Glucosio, Urea, Creatinina...',
            page: const UnitConverterPage(),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorItem(BuildContext context, {required IconData icon, required String title, required String subtitle, required Widget page}) {
    return Card(
      elevation: 2.0,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: FaIcon(
          icon,
          color: const Color(0xFF008240),
          size: 30,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => page));
        },
      ),
    );
  }
}

// ==============================================================================
// PAGINA: TEST METABOLICI E FUNZIONALI
// ==============================================================================
class MetabolicCalculatorsPage extends StatefulWidget {
  const MetabolicCalculatorsPage({super.key});

  @override
  State<MetabolicCalculatorsPage> createState() => _MetabolicCalculatorsPageState();
}

class _MetabolicCalculatorsPageState extends State<MetabolicCalculatorsPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Controller EMS Equino
  final _emsGlucoseCtrl = TextEditingController();
  final _emsInsulinCtrl = TextEditingController();
  String _risqiResult = '';
  String _mirgResult = '';
  String _emsInterpretation = '';

  // Controller Assorbimento
  final _absorbPreCtrl = TextEditingController();
  final _absorbPostCtrl = TextEditingController();
  String _absorbResult = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _emsGlucoseCtrl.dispose();
    _emsInsulinCtrl.dispose();
    _absorbPreCtrl.dispose();
    _absorbPostCtrl.dispose();
    super.dispose();
  }

  void _calculateEMS() {
    final double? glucose = double.tryParse(_emsGlucoseCtrl.text.replaceAll(',', '.'));
    final double? insulin = double.tryParse(_emsInsulinCtrl.text.replaceAll(',', '.'));

    if (glucose == null || insulin == null || glucose <= 0 || insulin <= 0) {
      setState(() {
        _emsInterpretation = 'Inserisci valori validi per Glucosio e Insulina.';
        _risqiResult = '';
        _mirgResult = '';
      });
      return;
    }

    final double risqi = 10 / sqrt(insulin);
    double mirg = 0.0;

    if (glucose > 30) {
      mirg = (800 - 0.3 * pow((insulin - 50), 2)) / (glucose - 30);
    } else {
      mirg = 0.0;
    }

    String interpretation = '';
    if (risqi < 0.32) {
      interpretation += '⚠️ RISQI < 0.32: Sospetta Insulino-Resistenza (IR).\n';
    } else {
      interpretation += '✅ RISQI Normale (> 0.32).\n';
    }

    if (mirg > 5.6) {
      interpretation += '⚠️ MIRG > 5.6: Sospetta Iperinsulinemia compensatoria.';
    } else {
      interpretation += '✅ MIRG Normale (< 5.6).';
    }

    setState(() {
      _risqiResult = 'RISQI: ${risqi.toStringAsFixed(3)}';
      _mirgResult = 'MIRG: ${mirg.toStringAsFixed(2)}';
      _emsInterpretation = interpretation;
    });
    FocusScope.of(context).unfocus();
  }

  void _calculateAbsorption() {
    final double? pre = double.tryParse(_absorbPreCtrl.text.replaceAll(',', '.'));
    final double? post = double.tryParse(_absorbPostCtrl.text.replaceAll(',', '.'));

    if (pre == null || post == null) return;

    final double delta = post - pre;
    final double percent = (pre > 0) ? (delta / pre) * 100 : 0;

    setState(() {
      _absorbResult = 'Delta (Diff): ${delta.toStringAsFixed(1)}\nIncremento: ${percent.toStringAsFixed(1)}%';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Metabolici'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'EMS Equino'),
            Tab(text: 'Assorbimento'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Calcolo RISQI & MIRG', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const Text('Proxy per Insulino-Resistenza nel cavallo.', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),
                _buildInputField(controller: _emsGlucoseCtrl, label: 'Glucosio Basale (mg/dL)', icon: FontAwesomeIcons.cube),
                const SizedBox(height: 16),
                _buildInputField(controller: _emsInsulinCtrl, label: 'Insulina Basale (uIU/mL)', icon: FontAwesomeIcons.syringe),
                const SizedBox(height: 24),
                ElevatedButton(onPressed: _calculateEMS, child: const Text('CALCOLA INDICI')),
                const SizedBox(height: 24),
                if (_risqiResult.isNotEmpty) ...[
                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          Text(_risqiResult, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue)),
                          Text(_mirgResult, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.purple)),
                          const Divider(),
                          Text(_emsInterpretation, style: const TextStyle(fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                  )
                ]
              ],
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Test di Assorbimento', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const Text('Calcolo del picco e della differenza (es. Test D-Xilosio, Curve glicemiche).', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),
                _buildInputField(controller: _absorbPreCtrl, label: 'Valore Basale (Pre)', icon: Icons.timer_off),
                const SizedBox(height: 16),
                _buildInputField(controller: _absorbPostCtrl, label: 'Valore Picco (Post)', icon: Icons.timer),
                const SizedBox(height: 24),
                ElevatedButton(onPressed: _calculateAbsorption, child: const Text('CALCOLA DELTA')),
                const SizedBox(height: 24),
                if (_absorbResult.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        border: Border.all(color: Colors.green),
                        borderRadius: BorderRadius.circular(8)
                    ),
                    child: Text(_absorbResult, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                  )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField({required TextEditingController controller, required String label, required IconData icon}) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
    );
  }
}

// ==============================================================================
// PAGINA: CONVERTITORI UNIVERSALI
// ==============================================================================
class UnitConverterPage extends StatefulWidget {
  const UnitConverterPage({super.key});

  @override
  State<UnitConverterPage> createState() => _UnitConverterPageState();
}

class _UnitConverterPageState extends State<UnitConverterPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  final _percentController = TextEditingController();
  final _mgMlController = TextEditingController();
  bool _isUpdatingPercent = false;
  bool _isUpdatingMgMl = false;

  final _stdValueCtrl = TextEditingController();
  final _siValueCtrl = TextEditingController();
  String _selectedAnalyte = 'Glucosio';

  final Map<String, Map<String, dynamic>> _analytesMap = {
    'Glucosio': {'factor': 0.0555, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Creatinina': {'factor': 88.4, 'std': 'mg/dL', 'si': 'µmol/L'},
    'Bilirubina': {'factor': 17.1, 'std': 'mg/dL', 'si': 'µmol/L'},
    'Urea (BUN)': {'factor': 0.357, 'std': 'mg/dL (BUN)', 'si': 'mmol/L (Urea)'},
    'Calcio': {'factor': 0.25, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Fosforo': {'factor': 0.323, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Magnesio': {'factor': 0.411, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Colesterolo': {'factor': 0.0259, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Trigliceridi': {'factor': 0.0113, 'std': 'mg/dL', 'si': 'mmol/L'},
    'Proteine/Albumina': {'factor': 10.0, 'std': 'g/dL', 'si': 'g/L'},
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _percentController.addListener(_onPercentChange);
    _mgMlController.addListener(_onMgMlChange);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _percentController.removeListener(_onPercentChange);
    _mgMlController.removeListener(_onMgMlChange);
    _percentController.dispose();
    _mgMlController.dispose();
    _stdValueCtrl.dispose();
    _siValueCtrl.dispose();
    super.dispose();
  }

  void _onPercentChange() {
    if (_isUpdatingPercent) return;
    _isUpdatingMgMl = true;
    final double? percent = double.tryParse(_percentController.text.replaceAll(',', '.'));
    if (percent != null) {
      final double mgMl = percent * 10;
      _mgMlController.text = mgMl.toStringAsFixed(2).replaceAll('.', ',');
    } else {
      _mgMlController.clear();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _isUpdatingMgMl = false);
  }

  void _onMgMlChange() {
    if (_isUpdatingMgMl) return;
    _isUpdatingPercent = true;
    final double? mgMl = double.tryParse(_mgMlController.text.replaceAll(',', '.'));
    if (mgMl != null) {
      final double percent = mgMl / 10;
      _percentController.text = percent.toStringAsFixed(2).replaceAll('.', ',');
    } else {
      _percentController.clear();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _isUpdatingPercent = false);
  }

  void _clearSolutionFields() {
    _percentController.clear();
    _mgMlController.clear();
    FocusScope.of(context).unfocus();
  }

  void _convertLabValues(bool fromStd) {
    double factor = _analytesMap[_selectedAnalyte]!['factor'];
    if (fromStd) {
      final double? std = double.tryParse(_stdValueCtrl.text.replaceAll(',', '.'));
      if (std != null) {
        _siValueCtrl.text = (std * factor).toStringAsFixed(2).replaceAll('.', ',');
      } else {
        _siValueCtrl.clear();
      }
    } else {
      final double? si = double.tryParse(_siValueCtrl.text.replaceAll(',', '.'));
      if (si != null) {
        _stdValueCtrl.text = (si / factor).toStringAsFixed(2).replaceAll('.', ',');
      } else {
        _stdValueCtrl.clear();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Convertitori Universali'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Soluzioni (%)'),
            Tab(text: 'Laboratorio'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Conversione % (p/v) ↔ mg/mL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 8),
                Text('1% = 1g/100mL = 10 mg/mL', style: TextStyle(color: Colors.grey.shade600)),
                const SizedBox(height: 24),
                TextField(
                  controller: _percentController,
                  decoration: InputDecoration(
                    labelText: 'Percentuale (%)',
                    prefixIcon: const Icon(FontAwesomeIcons.percent),
                    suffixIcon: _percentController.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: _clearSolutionFields) : null,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d*'))],
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Icon(FontAwesomeIcons.arrowRightArrowLeft, color: Colors.grey)),
                TextField(
                  controller: _mgMlController,
                  decoration: InputDecoration(
                    labelText: 'Concentrazione (mg/mL)',
                    prefixIcon: const Icon(FontAwesomeIcons.flask),
                    suffixIcon: _mgMlController.text.isNotEmpty ? IconButton(icon: const Icon(Icons.clear), onPressed: _clearSolutionFields) : null,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d*'))],
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Pulisci'),
                  onPressed: _clearSolutionFields,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                )
              ],
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Convertitore Analiti Lab', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _selectedAnalyte,
                  decoration: const InputDecoration(labelText: 'Seleziona Parametro', border: OutlineInputBorder(), prefixIcon: Icon(FontAwesomeIcons.vial)),
                  items: _analytesMap.keys.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _selectedAnalyte = v;
                        _stdValueCtrl.clear();
                        _siValueCtrl.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _stdValueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: 'Unità Standard',
                      border: const OutlineInputBorder(),
                      suffixText: _analytesMap[_selectedAnalyte]!['std']
                  ),
                  onChanged: (_) => _convertLabValues(true),
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Icon(FontAwesomeIcons.arrowRightArrowLeft, color: Colors.grey)),
                TextField(
                  controller: _siValueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                      labelText: 'Sistema Internazionale (SI)',
                      border: const OutlineInputBorder(),
                      suffixText: _analytesMap[_selectedAnalyte]!['si']
                  ),
                  onChanged: (_) => _convertLabValues(false),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Pulisci'),
                  onPressed: () { _stdValueCtrl.clear(); _siValueCtrl.clear(); },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ==============================================================================
// PAGINA: DOSAGGIO FARMACO CON SELEZIONE FORMULAZIONE
// ==============================================================================
class DosageCalculatorPage extends StatefulWidget {
  const DosageCalculatorPage({super.key});

  @override
  State<DosageCalculatorPage> createState() => _DosageCalculatorPageState();
}

class _DosageCalculatorPageState extends State<DosageCalculatorPage> {
  final _weightController = TextEditingController();
  final _dosageController = TextEditingController();
  final _concentrationController = TextEditingController();
  final _tabletDosageController = TextEditingController();
  final _unitDosageController = TextEditingController();

  DrugFormulation _selectedFormulation = DrugFormulation.injectableLiquid;
  bool _isDivisible = false;

  String _resultDose = '';
  String _resultOutput = '';
  String _errorMessage = '';

  final Map<DrugFormulation, IconData> _formulationIcons = {
    DrugFormulation.injectableLiquid: FontAwesomeIcons.syringe,
    DrugFormulation.tablet: FontAwesomeIcons.tablets,
    DrugFormulation.oralLiquid: FontAwesomeIcons.prescriptionBottleMedical,
    DrugFormulation.granulePowder: FontAwesomeIcons.cubesStacked,
  };

  void _calculateDosage() {
    setState(() {
      _resultDose = '';
      _resultOutput = '';
      _errorMessage = '';
    });

    final double? weight = double.tryParse(_weightController.text.replaceAll(',', '.'));
    final double? dosage = double.tryParse(_dosageController.text.replaceAll(',', '.'));

    if (weight == null || weight <= 0 || dosage == null || dosage < 0) {
      setState(() { _errorMessage = 'Errore: Peso e Dosaggio devono essere valori numerici validi (Peso > 0).'; });
      FocusScope.of(context).unfocus();
      return;
    }

    final double totalDoseMg = weight * dosage;
    setState(() {
      _resultDose = 'Dose Totale: ${totalDoseMg.toStringAsFixed(2).replaceAll('.', ',')} mg';
    });

    switch (_selectedFormulation) {
      case DrugFormulation.injectableLiquid:
      case DrugFormulation.oralLiquid:
        final double? concentration = double.tryParse(_concentrationController.text.replaceAll(',', '.'));
        if (concentration != null && concentration > 0) {
          final double volumeMl = totalDoseMg / concentration;
          setState(() { _resultOutput = 'Volume da Somministrare: ${volumeMl.toStringAsFixed(2).replaceAll('.', ',')} mL'; });
        } else {
          setState(() { _errorMessage = 'Errore: Inserisci una concentrazione valida (> 0).'; });
        }
        break;

      case DrugFormulation.tablet:
        final double? tabletDosage = double.tryParse(_tabletDosageController.text.replaceAll(',', '.'));
        if (tabletDosage != null && tabletDosage > 0) {
          final double numberOfUnits = totalDoseMg / tabletDosage;
          String resultText = _isDivisible
              ? '${numberOfUnits.toStringAsFixed(2).replaceAll('.', ',')} compresse'
              : '${numberOfUnits.ceil()} compresse (arrotondato per eccesso)';
          setState(() { _resultOutput = 'Numero Compresse: $resultText'; });
        } else {
          setState(() { _errorMessage = 'Errore: Inserisci un dosaggio valido per compressa (> 0).'; });
        }
        break;

      case DrugFormulation.granulePowder:
        final double? unitDosage = double.tryParse(_unitDosageController.text.replaceAll(',', '.'));
        if (unitDosage != null && unitDosage > 0) {
          final double numberOfUnits = totalDoseMg / unitDosage;
          String resultText = _isDivisible
              ? '${numberOfUnits.toStringAsFixed(2).replaceAll('.', ',')} unità (es. bustine, misurini)'
              : '${numberOfUnits.ceil()} unità (arrotondato per eccesso)';
          setState(() { _resultOutput = 'Numero Unità: $resultText'; });
        } else {
          setState(() { _errorMessage = 'Errore: Inserisci un dosaggio valido per unità (> 0).'; });
        }
        break;
    }
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _dosageController.dispose();
    _concentrationController.dispose();
    _tabletDosageController.dispose();
    _unitDosageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const Map<DrugFormulation, String> formulationNames = {
      DrugFormulation.injectableLiquid: 'Iniettabile / Liquido (mg/mL)',
      DrugFormulation.tablet: 'Compressa (mg/cpr)',
      DrugFormulation.oralLiquid: 'Liquido Orale (mg/mL)',
      DrugFormulation.granulePowder: 'Granulato / Polvere (mg/unità)',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calcolo Dosaggio Farmaco'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<DrugFormulation>(
              value: _selectedFormulation,
              decoration: const InputDecoration(labelText: 'Seleziona Formulazione'),
              items: DrugFormulation.values.map((formulation) {
                return DropdownMenuItem<DrugFormulation>(
                  value: formulation,
                  child: Row(
                    children: [
                      FaIcon(_formulationIcons[formulation], color: const Color(0xFF008240), size: 20),
                      const SizedBox(width: 10),
                      Text(formulationNames[formulation]!),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (DrugFormulation? newValue) {
                if (newValue != null) {
                  setState(() {
                    _selectedFormulation = newValue;
                    _resultDose = '';
                    _resultOutput = '';
                    _errorMessage = '';
                    if (newValue != DrugFormulation.injectableLiquid && newValue != DrugFormulation.oralLiquid) {
                      _concentrationController.clear();
                    }
                    if (newValue != DrugFormulation.tablet) _tabletDosageController.clear();
                    if (newValue != DrugFormulation.granulePowder) _unitDosageController.clear();
                  });
                }
              },
            ),
            const SizedBox(height: 20),
            _buildInputField(controller: _weightController, label: 'Peso Paziente (kg)', icon: FontAwesomeIcons.weightScale),
            const SizedBox(height: 16),
            _buildInputField(controller: _dosageController, label: 'Dosaggio Farmaco (mg/kg)', icon: FontAwesomeIcons.calculator),
            const SizedBox(height: 16),

            if (_selectedFormulation == DrugFormulation.injectableLiquid || _selectedFormulation == DrugFormulation.oralLiquid)
              _buildInputField(controller: _concentrationController, label: 'Concentrazione (mg/mL)', icon: FontAwesomeIcons.flaskVial, isLastField: true),

            if (_selectedFormulation == DrugFormulation.tablet)
              Column(
                children: [
                  _buildInputField(controller: _tabletDosageController, label: 'Dosaggio per Compressa (mg)', icon: FontAwesomeIcons.pills, isLastField: true),
                  _buildDivisibleCheckbox(context),
                ],
              ),

            if (_selectedFormulation == DrugFormulation.granulePowder)
              Column(
                children: [
                  _buildInputField(controller: _unitDosageController, label: 'Dosaggio per Unità (mg)', icon: FontAwesomeIcons.cubesStacked, isLastField: true),
                  _buildDivisibleCheckbox(context),
                ],
              ),

            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.calculate_outlined),
              label: const Text('Calcola Dosaggio'),
              onPressed: _calculateDosage,
            ),
            const SizedBox(height: 24),
            if (_errorMessage.isNotEmpty || _resultDose.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Risultati:', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF008240))),
                    const Divider(height: 16),
                    if (_errorMessage.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(_errorMessage, style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                      ),
                    if (_resultDose.isNotEmpty && !_errorMessage.contains('Errore')) _buildResultRow(_resultDose),
                    if (_resultOutput.isNotEmpty && !_errorMessage.contains('Errore')) _buildResultRow(_resultOutput, isBold: true, isSelectable: true),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivisibleCheckbox(BuildContext context) {
    if (_selectedFormulation != DrugFormulation.tablet && _selectedFormulation != DrugFormulation.granulePowder) {
      return const SizedBox.shrink();
    }
    return CheckboxListTile(
      title: const Text('Unità Divisibile? (es. compressa con linea di frattura)'),
      value: _isDivisible,
      onChanged: (bool? value) {
        setState(() {
          _isDivisible = value ?? false;
          if (_resultDose.isNotEmpty) _calculateDosage();
        });
      },
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }

  Widget _buildInputField({required TextEditingController controller, required String label, required IconData icon, bool isLastField = false}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12.0, right: 8.0),
          child: FaIcon(icon, size: 20, color: Colors.grey.shade600),
        ),
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d*'))],
      textInputAction: isLastField ? TextInputAction.done : TextInputAction.next,
      onSubmitted: (_) {
        if (isLastField) _calculateDosage(); else FocusScope.of(context).nextFocus();
      },
    );
  }

  Widget _buildResultRow(String text, {bool isBold = false, bool isSelectable = false}) {
    final style = TextStyle(
      fontSize: isBold ? 18 : 16,
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      color: isBold ? const Color(0xFF008240) : Colors.black87,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: isSelectable ? SelectableText(text, style: style) : Text(text, style: style),
    );
  }
}

// ==============================================================================
// PAGINA: FLUIDOTERAPIA & TRASFUSIONI
// ==============================================================================
class FluidTherapyCalculatorPage extends StatefulWidget {
  const FluidTherapyCalculatorPage({super.key});

  @override
  State<FluidTherapyCalculatorPage> createState() => _FluidTherapyCalculatorPageState();
}

class _FluidTherapyCalculatorPageState extends State<FluidTherapyCalculatorPage> {
  final _weightControllerFluids = TextEditingController();
  final _dehydrationController = TextEditingController();
  final _dripFactorController = TextEditingController();
  late TextEditingController _maintenanceRateController;

  final _currentHctController = TextEditingController();
  final _desiredHctController = TextEditingController();
  final _donorHctController = TextEditingController();
  String _selectedSpeciesForTransfusion = 'Cane';

  final Map<String, IconData> _speciesIcons = {
    'Cane': FontAwesomeIcons.dog,
    'Gatto': FontAwesomeIcons.cat,
    'Cavallo': FontAwesomeIcons.horse,
  };

  static const double _estimatedBloodVolumeDog = 90.0;
  static const double _estimatedBloodVolumeCat = 70.0;
  static const double _estimatedBloodVolumeHorse = 80.0;
  static const double _prbcApproxHct = 0.75;
  static const double _ffpDose = 15.0;
  static const double _defaultDonorHct = 0.40;

  String _maintenanceVol = '';
  String _deficitVol = '';
  String _totalVol24h = '';
  String _infusionRateMlH = '';
  String _infusionRateGttMin = '';
  String _fluidErrorMessage = '';

  String _wholeBloodVol = '';
  String _prbcVol = '';
  String _ffpVol = '';
  String _transfusionErrorMessage = '';

  @override
  void initState() {
    super.initState();
    _maintenanceRateController = TextEditingController(text: '60');
  }

  void _calculateFluidTherapy() {
    setState(() {
      _maintenanceVol = ''; _deficitVol = ''; _totalVol24h = '';
      _infusionRateMlH = ''; _infusionRateGttMin = ''; _fluidErrorMessage = '';
    });

    final double? weight = double.tryParse(_weightControllerFluids.text.replaceAll(',', '.'));
    final double? dehydration = double.tryParse(_dehydrationController.text.replaceAll(',', '.'));
    final int? dripFactor = int.tryParse(_dripFactorController.text);
    final double? maintenanceRate = double.tryParse(_maintenanceRateController.text.replaceAll(',', '.'));

    if (weight != null && weight > 0 &&
        dehydration != null && dehydration >= 0 && dehydration <= 100 &&
        dripFactor != null && dripFactor > 0 &&
        maintenanceRate != null && maintenanceRate > 0) {

      final double maintenanceMl = weight * maintenanceRate;
      final double deficitMl = weight * (dehydration / 100) * 1000;
      final double totalMl24h = maintenanceMl + deficitMl;
      final double rateMlH = totalMl24h / 24;
      final double rateGttMin = (rateMlH * dripFactor) / 60;

      setState(() {
        _maintenanceVol = 'Mantenimento (24h): ${maintenanceMl.toStringAsFixed(1).replaceAll('.', ',')} mL (basato su $maintenanceRate mL/kg/die)';
        _deficitVol = 'Volume Deficit: ${deficitMl.toStringAsFixed(1).replaceAll('.', ',')} mL';
        _totalVol24h = 'Volume Totale (24h): ${totalMl24h.toStringAsFixed(1).replaceAll('.', ',')} mL';
        _infusionRateMlH = 'Velocità Infusione: ${rateMlH.toStringAsFixed(1).replaceAll('.', ',')} mL/ora';
        _infusionRateGttMin = 'Velocità Infusione: ${rateGttMin.round()} gtt/minuto';
      });
    } else {
      setState(() { _fluidErrorMessage = 'Errore: Inserisci valori validi.\nPeso > 0, Disidratazione 0-100%, Rate > 0, Fattore Gocce > 0.'; });
    }
    FocusScope.of(context).unfocus();
  }

  void _calculateTransfusion() {
    setState(() {
      _wholeBloodVol = ''; _prbcVol = ''; _ffpVol = ''; _transfusionErrorMessage = '';
    });

    final double? weight = double.tryParse(_weightControllerFluids.text.replaceAll(',', '.'));
    final double? currentHct = double.tryParse(_currentHctController.text.replaceAll(',', '.'));
    final double? desiredHct = double.tryParse(_desiredHctController.text.replaceAll(',', '.'));

    if (weight == null || weight <= 0) {
      setState(() { _transfusionErrorMessage = 'Errore: Inserisci un Peso valido nella sezione fluidi.'; });
      FocusScope.of(context).unfocus();
      return;
    }

    if (currentHct == null || currentHct < 0 || currentHct > 100 ||
        desiredHct == null || desiredHct < 0 || desiredHct > 100 ||
        desiredHct <= currentHct) {
      setState(() { _transfusionErrorMessage = 'Errore: Inserisci HCT Attuale e Desiderato validi (0-100), con Desiderato > Attuale.'; });
      FocusScope.of(context).unfocus();
      return;
    }

    final double? donorHct = double.tryParse(_donorHctController.text.replaceAll(',', '.'));
    double donorPcvToUse = _defaultDonorHct;

    if (donorHct != null) {
      if (donorHct > 0 && donorHct <= 100) {
        donorPcvToUse = donorHct / 100;
      } else {
        setState(() { _transfusionErrorMessage = 'Errore: Il PCV Donatore inserito non è valido (deve essere tra 1 e 100).'; });
        FocusScope.of(context).unfocus();
        return;
      }
    }

    double estimatedBloodVolume = _estimatedBloodVolumeDog;
    if (_selectedSpeciesForTransfusion == 'Gatto') estimatedBloodVolume = _estimatedBloodVolumeCat;
    else if (_selectedSpeciesForTransfusion == 'Cavallo') estimatedBloodVolume = _estimatedBloodVolumeHorse;

    final double totalBloodVolumePatient = weight * estimatedBloodVolume;
    final double wholeBloodVolumeMl = totalBloodVolumePatient * (desiredHct / 100 - currentHct / 100) / donorPcvToUse;
    final double prbcVolumeMl = totalBloodVolumePatient * (desiredHct / 100 - currentHct / 100) / _prbcApproxHct;
    final double ffpVolumeMl = weight * _ffpDose;
    String donorHctString = (donorPcvToUse * 100).toStringAsFixed(0);

    setState(() {
      _wholeBloodVol = 'Sangue Intero: ${wholeBloodVolumeMl.toStringAsFixed(1).replaceAll('.', ',')} mL (PCV donatore ${donorHctString}%)';
      _prbcVol = 'Concentrati GR (PRBC): ${prbcVolumeMl.toStringAsFixed(1).replaceAll('.', ',')} mL';
      _ffpVol = 'Plasma Fresco Cong. (FFP): ${ffpVolumeMl.toStringAsFixed(1).replaceAll('.', ',')} mL (dose standard)';
    });
    FocusScope.of(context).unfocus();
  }

  @override
  void dispose() {
    _weightControllerFluids.dispose();
    _dehydrationController.dispose();
    _dripFactorController.dispose();
    _maintenanceRateController.dispose();
    _currentHctController.dispose();
    _desiredHctController.dispose();
    _donorHctController.dispose();
    super.dispose();
  }

  void _showDehydrationGuide(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Stima % Disidratazione'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildDehydrationRow('< 5% (Subclinica)', 'Non rilevabile, anamnesi di perdite (es. vomito/diarrea lievi).'),
                const Divider(),
                _buildDehydrationRow('5-7% (Lieve)', 'Mucose secche, TRC ~2 sec, lieve perdita elasticità cutanea (plica torna lentamente).'),
                const Divider(),
                _buildDehydrationRow('8-10% (Moderata)', 'TRC 2-3 sec, occhi infossati, plica cutanea persistente, polso debole.'),
                const Divider(),
                _buildDehydrationRow('10-12% (Grave)', 'TRC > 3 sec, plica cutanea non torna, shock, estremità fredde.'),
                const Divider(),
                _buildDehydrationRow('> 12% (Molto Grave)', 'Segni di shock ipovolemico, coma, morte imminente.'),
              ],
            ),
          ),
          actions: [TextButton(child: const Text('Chiudi'), onPressed: () => Navigator.of(context).pop())],
        );
      },
    );
  }

  Widget _buildDehydrationRow(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF008240))),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Map<String, String> localizedSpeciesNames = {'Cane': 'Cane', 'Gatto': 'Gatto', 'Cavallo': 'Cavallo'};
    String selectedSpeciesDisplay = localizedSpeciesNames[_selectedSpeciesForTransfusion] ?? 'Cane';

    return Scaffold(
      appBar: AppBar(title: const Text('Calcolo Fluidoterapia & Trasfusioni')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSectionTitle(context, 'Fluidoterapia Cristalloidi', icon: FontAwesomeIcons.prescriptionBottle),
            _buildInputField(controller: _weightControllerFluids, label: 'Peso Paziente (kg)', icon: FontAwesomeIcons.weightScale, isLastField: false),
            const SizedBox(height: 16),
            TextField(
              controller: _dehydrationController,
              decoration: InputDecoration(
                labelText: '% Disidratazione Stimata',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12.0, right: 8.0),
                  child: FaIcon(FontAwesomeIcons.percent, size: 20, color: Colors.grey.shade600),
                ),
                suffixIcon: IconButton(
                  icon: Icon(Icons.info_outline, color: Colors.blue.shade700),
                  onPressed: () => _showDehydrationGuide(context),
                  tooltip: 'Guida alla stima della disidratazione',
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d*'))],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
            const SizedBox(height: 16),
            _buildInputField(controller: _maintenanceRateController, label: 'Rate Mantenimento (mL/kg/die)', icon: FontAwesomeIcons.clock, isLastField: false),
            const SizedBox(height: 16),
            _buildInputField(controller: _dripFactorController, label: 'Fattore Gocce Deflussore (gtt/mL)', icon: FontAwesomeIcons.eyeDropper, isLastField: true, allowDecimal: false),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.calculate_outlined),
              label: const Text('Calcola Fluidi'),
              onPressed: _calculateFluidTherapy,
            ),
            const SizedBox(height: 24),
            if (_maintenanceVol.isNotEmpty || _fluidErrorMessage.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Risultati Calcolo Cristalloidi:', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF008240))),
                    const Divider(height: 16),
                    if (_fluidErrorMessage.isNotEmpty) Text(_fluidErrorMessage, style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w600)),
                    if (_maintenanceVol.isNotEmpty) _buildResultRow(_maintenanceVol),
                    if (_deficitVol.isNotEmpty) _buildResultRow(_deficitVol),
                    if (_totalVol24h.isNotEmpty) _buildResultRow(_totalVol24h, isBold: true),
                    if (_infusionRateMlH.isNotEmpty) _buildResultRow(_infusionRateMlH),
                    if (_infusionRateGttMin.isNotEmpty) _buildResultRow(_infusionRateGttMin, isBold: true, isSelectable: true),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            _buildSectionTitle(context, 'Guida Rapida Scelta Fluidi', icon: FontAwesomeIcons.circleInfo),
            _buildFluidGuideCard('Cristalloidi Isotonici (RL, NaCl 0.9%)', 'Fluidi di scelta per rianimazione e reidratazione.', Colors.green.shade50, Colors.green.shade700),
            _buildFluidGuideCard('Cristalloidi Ipotonici (Glucosata 5%, NaCl 0.45%)', 'Per trattare ipernatriemia o fornire acqua libera.', Colors.orange.shade50, Colors.orange.shade700),
            _buildFluidGuideCard('Cristalloidi Ipertonici (NaCl 7.5%)', 'Per rianimazione rapida in shock ipovolemico.', Colors.red.shade50, Colors.red.shade700),
            _buildFluidGuideCard('Colloidi (Plasma, Albumina, HES)', 'Per supporto oncotico in ipoproteinemia grave.', Colors.purple.shade50, Colors.purple.shade700),
            const SizedBox(height: 32),
            const Divider(thickness: 1.5),
            const SizedBox(height: 16),
            _buildSectionTitle(context, 'Calcolo Trasfusioni', icon: FontAwesomeIcons.handHoldingDroplet),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: DropdownButtonFormField<String>(
                value: selectedSpeciesDisplay,
                decoration: InputDecoration(
                    labelText: 'Specie (per volume ematico)',
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 12.0, right: 8.0),
                      child: FaIcon(FontAwesomeIcons.paw, size: 20, color: const Color(0xFF008240)),
                    )
                ),
                items: _speciesIcons.keys.map((String dataKey) {
                  return DropdownMenuItem<String>(
                    value: localizedSpeciesNames[dataKey],
                    child: Row(
                      children: [
                        FaIcon(_speciesIcons[dataKey], color: const Color(0xFF008240), size: 20),
                        const SizedBox(width: 10),
                        Text(localizedSpeciesNames[dataKey]!),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    final newDataKey = localizedSpeciesNames.entries.firstWhere((entry) => entry.value == newValue).key;
                    setState(() => _selectedSpeciesForTransfusion = newDataKey);
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
            _buildInputField(controller: _currentHctController, label: 'HCT / PCV Attuale (%)', icon: FontAwesomeIcons.percent, isLastField: false),
            const SizedBox(height: 16),
            _buildInputField(controller: _desiredHctController, label: 'HCT / PCV Desiderato (%)', icon: FontAwesomeIcons.bullseye, isLastField: false),
            const SizedBox(height: 16),
            _buildInputField(controller: _donorHctController, label: 'PCV Donatore (opzionale) (%)', icon: FontAwesomeIcons.vial, isLastField: true),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.bloodtype_outlined),
              label: const Text('Calcola Volumi Trasfusione'),
              onPressed: _calculateTransfusion,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            ),
            const SizedBox(height: 24),
            if (_wholeBloodVol.isNotEmpty || _transfusionErrorMessage.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12.0), border: Border.all(color: Colors.red.shade100)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Risultati Calcolo Trasfusione:', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: Colors.red.shade800)),
                    Divider(height: 16, color: Colors.red.shade100),
                    if (_transfusionErrorMessage.isNotEmpty) Text(_transfusionErrorMessage, style: TextStyle(color: Colors.red.shade800, fontWeight: FontWeight.w600)),
                    if (_wholeBloodVol.isNotEmpty) _buildResultRow(_wholeBloodVol, isBold: true, isSelectable: true, color: Colors.red.shade800),
                    if (_prbcVol.isNotEmpty) _buildResultRow(_prbcVol, isBold: true, isSelectable: true, color: Colors.red.shade800),
                    if (_ffpVol.isNotEmpty) _buildResultRow(_ffpVol, isBold: false, isSelectable: true, color: Colors.red.shade800),
                    const SizedBox(height: 12),
                    Text('ATTENZIONE: I dati sono stime cliniche. Crossmatch e classificazione gruppo obbligatori prima della trasfusione.', style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.red.shade900)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputField({required TextEditingController controller, required String label, required IconData icon, required bool isLastField, bool allowDecimal = true}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 12.0, right: 8.0),
          child: FaIcon(icon, size: 20, color: Colors.grey.shade600),
        ),
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: allowDecimal ? [FilteringTextInputFormatter.allow(RegExp(r'^\d+[,.]?\d*'))] : [FilteringTextInputFormatter.digitsOnly],
      textInputAction: isLastField ? TextInputAction.done : TextInputAction.next,
    );
  }

  Widget _buildResultRow(String text, {bool isBold = false, bool isSelectable = false, Color? color}) {
    final style = TextStyle(fontSize: isBold ? 17 : 16, fontWeight: isBold ? FontWeight.bold : FontWeight.normal, color: color ?? (isBold ? const Color(0xFF008240) : Colors.black87));
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4.0), child: isSelectable ? SelectableText(text, style: style) : Text(text, style: style));
  }

  Widget _buildSectionTitle(BuildContext context, String title, {IconData? icon}){
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, top: 8.0),
      child: Row(
        children: [
          if (icon != null) ...[FaIcon(icon, color: const Color(0xFF008240), size: 20), const SizedBox(width: 8)],
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF008240))),
        ],
      ),
    );
  }

  Widget _buildFluidGuideCard(String title, String description, Color bgColor, Color titleColor) {
    return Card(
      elevation: 1.0,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: titleColor, fontSize: 15)),
            const SizedBox(height: 4),
            Text(description, style: TextStyle(color: titleColor.withOpacity(0.9), fontSize: 13)),
          ],
        ),
      ),
    );
  }
}