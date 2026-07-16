import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

// --- IMPORT EOP BASE CON PERCORSI RELATIVI ---
import 'eop_cardio_page.dart';
import 'eop_respiratorio_page.dart';
import 'eop_digerente_page.dart';
import 'eop_nervoso_page.dart';
import 'eop_endocrino_page.dart';

// --- IMPORT NUOVI EOP SPECIALISTICI ---
import 'eop_muscoloscheletrico_page.dart';
import 'eop_oftalmico_page.dart';
import 'eop_genitale_page.dart';
import 'eop_tegumentario_page.dart';
import 'eop_ematopoietico_page.dart';
import 'eop_urinario_page.dart';
import 'eop_muscolare_page.dart';

// --- IMPORT PAGINE ESTERNE ---
import 'classyfarm_page.dart';
import 'intervento_page.dart';
import 'eop_collaterali_page.dart';
import 'eop_diagnosi_page.dart';

class StudentCaselogWeb extends StatefulWidget {
  final int annoDiCorso;
  final String? caseId;
  final Map<String, dynamic>? initialData;

  const StudentCaselogWeb({
    super.key,
    required this.annoDiCorso,
    this.caseId,
    this.initialData,
  });

  @override
  State<StudentCaselogWeb> createState() => _StudentCaselogWebState();
}

class _StudentCaselogWebState extends State<StudentCaselogWeb> {
  final _pageController = PageController();
  int _currentPageIndex = 0;
  final int _totalPages = 7;

  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata Ufficiale

  // Gestione delle Tab su schermi mobili
  int _activeMobileTab = 0;
  String? _currentEditingCaseId;

  // --- CONTROLLER PAGINA 1 (ANAMNESI) ---
  final _anamnesiFormKey = GlobalKey<FormState>();
  final _patientIdController = TextEditingController();
  final _patientNameController = TextEditingController();
  final _luogoAltroController = TextEditingController();
  final _motivoVisitaController = TextEditingController();
  final _sintomatologiaController = TextEditingController();
  final _inizioSintomiController = TextEditingController();
  final _progressioneSintomiController = TextEditingController();
  final _trattamentiController = TextEditingController();
  final _rispostaTrattamentiController = TextEditingController();
  final _storiaRecenteController = TextEditingController();
  final _noteAnamnesticheController = TextEditingController();
  String? _selectedMateria;
  String? _selectedSpecie;
  String? _selectedLuogo;
  String? _selectedTipoVisita = 'Visita Caso Singolo';
  DateTime? _selectedVisitaDate;
  final _visitaDateController = TextEditingController();

  String _studentNomeCompleto = '';
  String _studentEmail = '';

  // --- CONTROLLER PAGINA 2 (EOG) ---
  final _eogFormKey = GlobalKey<FormState>();
  final _tempController = TextEditingController();
  final _fcController = TextEditingController();
  final _frController = TextEditingController();
  final _bcsController = TextEditingController();
  final _trcController = TextEditingController();
  final _mucoseController = TextEditingController();
  final _plicaController = TextEditingController();
  final _eogStatoSensorioController = TextEditingController();
  final _eogAtteggiamentoController = TextEditingController();
  final _eogAndaturaController = TextEditingController();
  final _eogNoteDistanzaController = TextEditingController();
  final _eogIntegritaController = TextEditingController();
  final _eogMantelloController = TextEditingController();
  final _eogEctoparassitiController = TextEditingController();
  final _eogLinfMandibolariController = TextEditingController();
  final _eogLinfPrescapolariController = TextEditingController();
  final _eogLinfPopliteiController = TextEditingController();
  final _eogLinfIntermandibolariController = TextEditingController();
  final _eogLinfRetromandibolariController = TextEditingController();
  final _eogLinfPrecruraliController = TextEditingController();
  final _eogLinfSopramammariController = TextEditingController();
  final _eogNoteRavvicinatoController = TextEditingController();
  final _eogAppetitoController = TextEditingController();
  final _eogSeteController = TextEditingController();
  final _eogDefecazioneController = TextEditingController();
  final _eogMinzioneController = TextEditingController();
  final _eogNoteFinaliController = TextEditingController();

  // --- DATI PAGINA 3 (CLASSYFARM) ---
  Map<String, dynamic>? _classyfarmData;

  // --- DATI PAGINA 4 (INTERVENTO) ---
  Map<String, dynamic>? _interventoData;

  // --- STATO E DATI PAGINA 5 (EOP) ---
  bool _isEopCardioCompleted = false;
  bool _isEopRespCompleted = false;
  bool _isEopDigCompleted = false;
  bool _isEopNervCompleted = false;
  bool _isEopEndoCompleted = false;
  bool _isEopMuscScheletricoCompleted = false;
  bool _isEopOftalmicoCompleted = false;
  bool _isEopGenitaleCompleted = false;
  bool _isEopTegumentarioCompleted = false;
  bool _isEopEmatopoieticoCompleted = false;
  bool _isEopUrinarioCompleted = false;
  bool _isEopMuscolareCompleted = false;

  Map<String, dynamic> _eopCardioData = {};
  Map<String, dynamic> _eopRespData = {};
  Map<String, dynamic> _eopDigData = {};
  Map<String, dynamic> _eopNervData = {};
  Map<String, dynamic> _eopEndoData = {};
  Map<String, dynamic> _eopMuscScheletricoData = {};
  Map<String, dynamic> _eopOftalmicoData = {};
  Map<String, dynamic> _eopGenitaleData = {};
  Map<String, dynamic> _eopTegumentarioData = {};
  Map<String, dynamic> _eopEmatopoieticoData = {};
  Map<String, dynamic> _eopUrinarioData = {};
  Map<String, dynamic> _eopMuscolareData = {};

  // --- DATI PAGINA 6 E 7 ---
  Map<String, dynamic> _collateraliData = {};
  bool _isCollateraliCompleted = false;

  Map<String, dynamic> _diagnosiData = {};
  bool _isDiagnosiCompleted = false;

  // Liste Dati
  final List<String> _materie = ['Medicina Interna', 'Chirurgia', 'Patologia Clinica', 'Diagnostica per Immagini', 'Malattie Infettive', 'Altro'];
  final Map<String, IconData> _speciesIcons = {
    'Cane': FontAwesomeIcons.dog,
    'Gatto': FontAwesomeIcons.cat,
    'Bovino': FontAwesomeIcons.cow,
    'Cavallo': FontAwesomeIcons.horse,
    'Ovicaprino': FontAwesomeIcons.tags,
    'Suino': FontAwesomeIcons.piggyBank,
    'Altro': FontAwesomeIcons.circleQuestion,
  };
  final List<String> _luoghi = ['Policlinico Gregorio VII', 'Equivet', 'Maccarese', 'Altro'];
  final List<String> _tipiVisita = ['Visita Caso Singolo', 'Valutazione Mandria (Classyfarm)', 'Intervento/Profilassi di Mandria'];
  final List<String> _specieClassyfarm = ['Bovino', 'Ovicaprino', 'Suino'];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchStudentInfo();
    if (widget.initialData != null) {
      _prefillData(widget.initialData!);
      _currentEditingCaseId = widget.caseId;
    }
  }

  Future<void> _fetchStudentInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() { _studentEmail = user.email ?? 'N/D'; });
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        final String nome = data['nome'] ?? '';
        final String cognome = data['cognome'] ?? '';
        if (nome.isNotEmpty || cognome.isNotEmpty) {
          setState(() { _studentNomeCompleto = '$nome $cognome'.trim(); });
        }
      }
    } catch (e) { debugPrint('Errore fetchStudentInfo: $e'); }
  }

  void _prefillData(Map<String, dynamic> data) {
    // 1. Anamnesi
    _patientIdController.text = data['patientId'] ?? '';
    _patientNameController.text = data['patientName'] ?? '';
    _motivoVisitaController.text = data['motivoVisita'] ?? '';
    _selectedMateria = data['materia'];
    _selectedSpecie = data['specie'];

    if (data['luogo'] != null) {
      if (_luoghi.contains(data['luogo'])) {
        _selectedLuogo = data['luogo'];
      } else {
        _selectedLuogo = 'Altro';
        _luogoAltroController.text = data['luogo'];
      }
    }

    _selectedTipoVisita = data['tipoVisita'] ?? 'Visita Caso Singolo';

    if (data['dataVisita'] != null) {
      _selectedVisitaDate = (data['dataVisita'] as Timestamp).toDate();
      _visitaDateController.text = DateFormat('dd/MM/yyyy').format(_selectedVisitaDate!);
    }

    final anamnesi = data['anamnesi'] as Map<String, dynamic>? ?? {};
    _sintomatologiaController.text = anamnesi['sintomatologia'] ?? '';
    _inizioSintomiController.text = anamnesi['inizioSintomi'] ?? '';
    _progressioneSintomiController.text = anamnesi['progressioneSintomi'] ?? '';
    _trattamentiController.text = anamnesi['trattamenti'] ?? '';
    _rispostaTrattamentiController.text = anamnesi['rispostaTrattamenti'] ?? '';
    _storiaRecenteController.text = anamnesi['storiaRecente'] ?? '';
    _noteAnamnesticheController.text = anamnesi['noteLibere'] ?? '';

    // 2. EOG
    final eog = data['eog'] as Map<String, dynamic>? ?? {};
    _tempController.text = eog['temperatura'] ?? '';
    _fcController.text = eog['fc'] ?? '';
    _frController.text = eog['fr'] ?? '';
    _bcsController.text = eog['bcs'] ?? '';
    _trcController.text = eog['trc'] ?? '';
    _mucoseController.text = eog['mucose'] ?? '';
    _plicaController.text = eog['plica'] ?? '';
    _eogStatoSensorioController.text = eog['statoSensorio'] ?? '';
    _eogAtteggiamentoController.text = eog['atteggiamento'] ?? '';
    _eogAndaturaController.text = eog['andatura'] ?? '';
    _eogNoteDistanzaController.text = eog['noteDistanza'] ?? '';
    _eogIntegritaController.text = eog['integritaCute'] ?? '';
    _eogMantelloController.text = eog['mantello'] ?? '';
    _eogEctoparassitiController.text = eog['ectoparassiti'] ?? '';
    _eogNoteRavvicinatoController.text = eog['noteRavvicinato'] ?? '';
    _eogAppetitoController.text = eog['appetitoRum'] ?? '';
    _eogSeteController.text = eog['sete'] ?? '';
    _eogDefecazioneController.text = eog['defecazione'] ?? '';
    _eogMinzioneController.text = eog['minzione'] ?? '';
    _eogNoteFinaliController.text = eog['noteFinali'] ?? '';

    final linfonodi = eog['linfonodi'] as Map<String, dynamic>? ?? {};
    _eogLinfMandibolariController.text = linfonodi['mandibolari'] ?? '';
    _eogLinfPrescapolariController.text = linfonodi['prescapolari'] ?? '';
    _eogLinfPopliteiController.text = linfonodi['poplitei'] ?? '';
    _eogLinfIntermandibolariController.text = linfonodi['intermandibolari'] ?? '';
    _eogLinfRetromandibolariController.text = linfonodi['retromandibolari'] ?? '';
    _eogLinfPrecruraliController.text = linfonodi['precrurali'] ?? '';
    _eogLinfSopramammariController.text = linfonodi['sopramammari'] ?? '';

    // 3. Moduli Speciali
    _classyfarmData = data['classyfarm'] != null && (data['classyfarm'] as Map).isNotEmpty ? data['classyfarm'] : null;
    _interventoData = data['intervento'] != null && (data['intervento'] as Map).isNotEmpty ? data['intervento'] : null;

    // 4. EOP (Stati e Dati)
    final eopComp = data['eopCompletati'] as Map<String, dynamic>? ?? {};
    _isEopCardioCompleted = eopComp['cardio'] ?? false;
    _isEopRespCompleted = eopComp['respiratorio'] ?? false;
    _isEopDigCompleted = eopComp['digerente'] ?? false;
    _isEopNervCompleted = eopComp['nervoso'] ?? false;
    _isEopEndoCompleted = eopComp['endocrino'] ?? false;
    _isEopMuscScheletricoCompleted = eopComp['muscoloscheletrico'] ?? false;
    _isEopOftalmicoCompleted = eopComp['oftalmico'] ?? false;
    _isEopGenitaleCompleted = eopComp['genitale'] ?? false;
    _isEopTegumentarioCompleted = eopComp['tegumentario'] ?? false;
    _isEopEmatopoieticoCompleted = eopComp['ematopoietico'] ?? false;
    _isEopUrinarioCompleted = eopComp['urinario'] ?? false;
    _isEopMuscolareCompleted = eopComp['muscolare'] ?? false;

    final eopDet = data['eopDettagli'] as Map<String, dynamic>? ?? {};
    _eopCardioData = eopDet['cardio'] ?? {};
    _eopRespData = eopDet['respiratorio'] ?? {};
    _eopDigData = eopDet['digerente'] ?? {};
    _eopNervData = eopDet['nervoso'] ?? {};
    _eopEndoData = eopDet['endocrino'] ?? {};
    _eopMuscScheletricoData = eopDet['muscoloscheletrico'] ?? {};
    _eopOftalmicoData = eopDet['oftalmico'] ?? {};
    _eopGenitaleData = eopDet['genitale'] ?? {};
    _eopTegumentarioData = eopDet['tegumentario'] ?? {};
    _eopEmatopoieticoData = eopDet['ematopoietico'] ?? {};
    _eopUrinarioData = eopDet['urinario'] ?? {};
    _eopMuscolareData = eopDet['muscolare'] ?? {};

    // 5. Collaterali
    final collaterali = data['collaterali'] as Map<String, dynamic>? ?? {};
    if (collaterali.isNotEmpty) {
      _collateraliData = collaterali;
      _isCollateraliCompleted = true;
    }

    // 6. Diagnosi
    final diagnosi = data['diagnosi_terapia'] as Map<String, dynamic>? ?? {};
    if (diagnosi.isNotEmpty) {
      _diagnosiData = diagnosi;
      _isDiagnosiCompleted = true;
    }
  }

  void _loadCaseIntoWizard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    _prefillData(data);
    setState(() {
      _currentEditingCaseId = doc.id;
      _activeMobileTab = 0;
      _currentPageIndex = 0;
    });
    _pageController.jumpToPage(0);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bozza caricata! Ora puoi completarla.'), backgroundColor: Colors.blue));
  }

  Future<void> _saveCase({bool validateFinalStep = false}) async {
    if (_currentPageIndex == 0 && !_anamnesiFormKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Compila i campi obbligatori di Pagina 1.'), backgroundColor: Colors.orange));
      return;
    }

    if (validateFinalStep && !_isDiagnosiCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Devi completare la Diagnosi (Pagina 7) prima di inviare.'), backgroundColor: Colors.red));
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() { _isLoading = true; });

    try {
      Map<String, String> linfonodiData = {
        'mandibolari': _eogLinfMandibolariController.text.trim(),
        'prescapolari': _eogLinfPrescapolariController.text.trim(),
        'poplitei': _eogLinfPopliteiController.text.trim(),
        'intermandibolari': _eogLinfIntermandibolariController.text.trim(),
        'retromandibolari': _eogLinfRetromandibolariController.text.trim(),
        'precrurali': _eogLinfPrecruraliController.text.trim(),
        'sopramammari': _eogLinfSopramammariController.text.trim(),
      };

      Map<String, dynamic> caseData = {
        'studentId': user.uid,
        'studentEmail': _studentEmail,
        'studentName': _studentNomeCompleto.isNotEmpty ? _studentNomeCompleto : _studentEmail,
        'patientId': _patientIdController.text.trim(),
        'patientName': _patientNameController.text.trim(),
        'materia': _selectedMateria,
        'specie': _selectedSpecie,
        'luogo': _selectedLuogo == 'Altro' ? _luogoAltroController.text.trim() : _selectedLuogo,
        'procedureName': _motivoVisitaController.text.trim().isNotEmpty
            ? _motivoVisitaController.text.trim()
            : (_patientNameController.text.isNotEmpty ? "Caso di ${_patientNameController.text}" : "Nuovo Caso Clinico"),
        'motivoVisita': _motivoVisitaController.text.trim(),
        'tipoVisita': _selectedTipoVisita,
        'date': _selectedVisitaDate != null ? DateFormat('dd/MM/yyyy').format(_selectedVisitaDate!) : DateFormat('dd/MM/yyyy').format(DateTime.now()),
        'dataVisita': _selectedVisitaDate != null ? Timestamp.fromDate(_selectedVisitaDate!) : null,
        'anamnesi': {
          'sintomatologia': _sintomatologiaController.text.trim(),
          'inizioSintomi': _inizioSintomiController.text.trim(),
          'progressioneSintomi': _progressioneSintomiController.text.trim(),
          'trattamenti': _trattamentiController.text.trim(),
          'rispostaTrattamenti': _rispostaTrattamentiController.text.trim(),
          'storiaRecente': _storiaRecenteController.text.trim(),
          'noteLibere': _noteAnamnesticheController.text.trim(),
        },
        'eog': {
          'temperatura': _tempController.text.trim(),
          'fc': _fcController.text.trim(),
          'fr': _frController.text.trim(),
          'bcs': _bcsController.text.trim(),
          'trc': _trcController.text.trim(),
          'mucose': _mucoseController.text.trim(),
          'plica': _plicaController.text.trim(),
          'statoSensorio': _eogStatoSensorioController.text.trim(),
          'atteggiamento': _eogAtteggiamentoController.text.trim(),
          'andatura': _eogAndaturaController.text.trim(),
          'noteDistanza': _eogNoteDistanzaController.text.trim(),
          'integritaCute': _eogIntegritaController.text.trim(),
          'mantello': _eogMantelloController.text.trim(),
          'ectoparassiti': _eogEctoparassitiController.text.trim(),
          'linfonodi': linfonodiData,
          'noteRavvicinato': _eogNoteRavvicinatoController.text.trim(),
          'appetitoRum': _eogAppetitoController.text.trim(),
          'sete': _eogSeteController.text.trim(),
          'defecazione': _eogDefecazioneController.text.trim(),
          'minzione': _eogMinzioneController.text.trim(),
          'noteFinali': _eogNoteFinaliController.text.trim(),
        },
        'classyfarm': _classyfarmData ?? {},
        'intervento': _interventoData ?? {},
        'eopCompletati': {
          'cardio': _isEopCardioCompleted,
          'respiratorio': _isEopRespCompleted,
          'digerente': _isEopDigCompleted,
          'nervoso': _isEopNervCompleted,
          'endocrino': _isEopEndoCompleted,
          'muscoloscheletrico': _isEopMuscScheletricoCompleted,
          'oftalmico': _isEopOftalmicoCompleted,
          'genitale': _isEopGenitaleCompleted,
          'tegumentario': _isEopTegumentarioCompleted,
          'ematopoietico': _isEopEmatopoieticoCompleted,
          'urinario': _isEopUrinarioCompleted,
          'muscolare': _isEopMuscolareCompleted,
        },
        'eopDettagli': {
          'cardio': _eopCardioData,
          'respiratorio': _eopRespData,
          'digerente': _eopDigData,
          'nervoso': _eopNervData,
          'endocrino': _eopEndoData,
          'muscoloscheletrico': _eopMuscScheletricoData,
          'oftalmico': _eopOftalmicoData,
          'genitale': _eopGenitaleData,
          'tegumentario': _eopTegumentarioData,
          'ematopoietico': _eopEmatopoieticoData,
          'urinario': _eopUrinarioData,
          'muscolare': _eopMuscolareData,
        },
        'collaterali': _collateraliData,
        'diagnosi_terapia': _diagnosiData,
        'status': validateFinalStep ? 'Inviato' : 'Bozza',
        'createdAt': FieldValue.serverTimestamp(),
      };

      // REGOLA: Salva i dati della ricetta medica/terapia solo se lo studente è almeno al 4° anno
      if (widget.annoDiCorso >= 4 && _diagnosiData.containsKey('prescription')) {
        caseData['prescription'] = _diagnosiData['prescription'];
      }

      final String? targetId = _currentEditingCaseId ?? widget.caseId;
      if (targetId != null) {
        await FirebaseFirestore.instance.collection('caselogs').doc(targetId).set(caseData, SetOptions(merge: true));
      } else {
        await FirebaseFirestore.instance.collection('caselogs').add(caseData);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(validateFinalStep ? 'Caso inviato con successo per la convalida!' : 'Bozza salvata con successo!'),
          backgroundColor: validateFinalStep ? Colors.green : Colors.blue,
        ));
        if (validateFinalStep) {
          _resetWizard();
        } else {
          setState(() {}); // Ricarica storico locale
        }
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() { _isLoading = false; });
    }
  }

  void _resetWizard() {
    _anamnesiFormKey.currentState?.reset();
    _eogFormKey.currentState?.reset();

    _patientIdController.clear();
    _patientNameController.clear();
    _luogoAltroController.clear();
    _motivoVisitaController.clear();
    _sintomatologiaController.clear();
    _inizioSintomiController.clear();
    _progressioneSintomiController.clear();
    _trattamentiController.clear();
    _rispostaTrattamentiController.clear();
    _storiaRecenteController.clear();
    _noteAnamnesticheController.clear();
    _tempController.clear();
    _fcController.clear();
    _frController.clear();
    _bcsController.clear();
    _trcController.clear();
    _mucoseController.clear();
    _plicaController.clear();
    _eogStatoSensorioController.clear();
    _eogAtteggiamentoController.clear();
    _eogAndaturaController.clear();
    _eogNoteDistanzaController.clear();
    _eogIntegritaController.clear();
    _eogMantelloController.clear();
    _eogEctoparassitiController.clear();
    _eogLinfMandibolariController.clear();
    _eogLinfPrescapolariController.clear();
    _eogLinfPopliteiController.clear();
    _eogLinfIntermandibolariController.clear();
    _eogLinfRetromandibolariController.clear();
    _eogLinfPrecruraliController.clear();
    _eogLinfSopramammariController.clear();
    _eogNoteRavvicinatoController.clear();
    _eogAppetitoController.clear();
    _eogSeteController.clear();
    _eogDefecazioneController.clear();
    _eogMinzioneController.clear();
    _eogNoteFinaliController.clear();

    setState(() {
      _currentPageIndex = 0;
      _currentEditingCaseId = null;
      _selectedMateria = null;
      _selectedSpecie = null;
      _selectedLuogo = null;
      _selectedTipoVisita = 'Visita Caso Singolo';
      _selectedVisitaDate = null;
      _visitaDateController.clear();
      _classyfarmData = null;
      _interventoData = null;
      _eopCardioData.clear();
      _eopRespData.clear();
      _eopDigData.clear();
      _eopNervData.clear();
      _eopEndoData.clear();
      _eopMuscScheletricoData.clear();
      _eopOftalmicoData.clear();
      _eopGenitaleData.clear();
      _eopTegumentarioData.clear();
      _eopEmatopoieticoData.clear();
      _eopUrinarioData.clear();
      _eopMuscolareData.clear();
      _isEopCardioCompleted = false;
      _isEopRespCompleted = false;
      _isEopDigCompleted = false;
      _isEopNervCompleted = false;
      _isEopEndoCompleted = false;
      _isEopMuscScheletricoCompleted = false;
      _isEopOftalmicoCompleted = false;
      _isEopGenitaleCompleted = false;
      _isEopTegumentarioCompleted = false;
      _isEopEmatopoieticoCompleted = false;
      _isEopUrinarioCompleted = false;
      _isEopMuscolareCompleted = false;
      _collateraliData.clear();
      _isCollateraliCompleted = false;
      _diagnosiData.clear();
      _isDiagnosiCompleted = false;
    });

    _pageController.jumpToPage(0);
  }

  void _goToNextPage() {
    if (_currentPageIndex == 0 && !_anamnesiFormKey.currentState!.validate()) return;
    int nextPage = _currentPageIndex + 1;
    bool isClassyfarmSpecie = _selectedSpecie != null && _specieClassyfarm.contains(_selectedSpecie!);
    if (_currentPageIndex == 0) {
      if (isClassyfarmSpecie && _selectedTipoVisita == 'Valutazione Mandria (Classyfarm)') nextPage = 2;
      else if (_selectedTipoVisita == 'Intervento/Profilassi di Mandria') nextPage = 3;
      else nextPage = 1;
    } else if (_currentPageIndex == 1) nextPage = 4;
    else if (_currentPageIndex == 2) nextPage = 6;
    else if (_currentPageIndex == 3) nextPage = 6;
    else if (_currentPageIndex == 4) nextPage = 5;
    else if (_currentPageIndex == 5) nextPage = 6;

    if (nextPage < _totalPages) {
      setState(() { _currentPageIndex = nextPage; });
      _pageController.animateToPage(nextPage, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  void _goToPreviousPage() {
    int prevPage = _currentPageIndex - 1;
    bool isClassyfarmSpecie = _selectedSpecie != null && _specieClassyfarm.contains(_selectedSpecie!);
    if (_currentPageIndex == 6) {
      if (isClassyfarmSpecie && _selectedTipoVisita == 'Valutazione Mandria (Classyfarm)') prevPage = 2;
      else if (_selectedTipoVisita == 'Intervento/Profilassi di Mandria') prevPage = 3;
      else prevPage = 5;
    } else if (_currentPageIndex == 5) prevPage = 4;
    else if (_currentPageIndex == 4) prevPage = 1;
    else if (_currentPageIndex == 3) prevPage = 0;
    else if (_currentPageIndex == 2) prevPage = 0;
    else if (_currentPageIndex == 1) prevPage = 0;

    if (prevPage >= 0) {
      setState(() { _currentPageIndex = prevPage; });
      _pageController.animateToPage(prevPage, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  bool _isFinalStep() { return _currentPageIndex == 6; }

  Future<void> _selectVisitaDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context, initialDate: _selectedVisitaDate ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime.now(),
    );
    if (picked != null) setState(() { _selectedVisitaDate = picked; _visitaDateController.text = DateFormat('dd/MM/yyyy').format(picked); });
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isMobile = screenWidth < 900;

    if (isMobile) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: Column(
          children: [
            Container(
              decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _activeMobileTab = 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _activeMobileTab == 0 ? primaryGreen : Colors.transparent, width: 3))),
                        child: Center(child: Text("Nuovo Caso (Wizard)", style: TextStyle(fontWeight: FontWeight.bold, color: _activeMobileTab == 0 ? primaryGreen : Colors.grey))),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _activeMobileTab = 1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: _activeMobileTab == 1 ? primaryGreen : Colors.transparent, width: 3))),
                        child: Center(child: Text("Storico Caselog", style: TextStyle(fontWeight: FontWeight.bold, color: _activeMobileTab == 1 ? primaryGreen : Colors.grey))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _activeMobileTab == 0 ? _buildWizardScaffold() : Padding(padding: const EdgeInsets.all(16), child: _buildHistoryPanel()),
            )
          ],
        ),
      );
    }

    // LAYOUT DESKTOP
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400), // Ottimizzazione Ultrawide PC
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: _buildWizardScaffold()),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: Padding(padding: const EdgeInsets.only(left: 12, right: 16, top: 16, bottom: 16), child: _buildHistoryPanel())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWizardScaffold() {
    bool isFinalPage = _isFinalStep();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_currentEditingCaseId == null ? 'Nuovo Caso' : 'Modifica Bozza'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          if (!isFinalPage)
            TextButton.icon(
              icon: const Icon(Icons.save_as_outlined, color: Colors.white),
              label: const Text('Salva Bozza', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: _isLoading ? null : () => _saveCase(validateFinalStep: false),
            )
        ],
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (index) { setState(() { _currentPageIndex = index; }); },
        children: [
          _buildAnamnesisPage(context),
          _buildEogChecklistPage(context),
          _buildClassyfarmLaunchPage(context),
          _buildInterventoPage(context),
          _buildEopSelectionMenu(context),
          _buildCollateraliLaunchPage(context),
          _buildDiagnosiLaunchPage(context),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        color: Colors.grey.shade50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton.icon(
              icon: const Icon(Icons.arrow_back_ios),
              label: const Text('Indietro'),
              onPressed: _currentPageIndex == 0 ? null : _goToPreviousPage,
            ),
            ElevatedButton.icon(
              icon: Icon(isFinalPage ? Icons.cloud_upload : Icons.arrow_forward_ios, color: Colors.white),
              label: Text(isFinalPage ? 'INVIA AL DOCENTE' : 'Avanti', style: const TextStyle(color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: isFinalPage ? Colors.green.shade700 : primaryGreen,
              ),
              onPressed: _isLoading ? null : (isFinalPage ? () => _saveCase(validateFinalStep: true) : _goToNextPage),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI BUILDERS ---

  Widget _buildAnamnesisPage(BuildContext context) {
    bool showTipoVisita = _selectedSpecie != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _anamnesiFormKey,
        child: Column(
          children: [
            Text('Pagina 1: Anamnesi & Dati Base', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF1B5E20))),
            const SizedBox(height: 24),
            TextFormField(controller: _visitaDateController, decoration: const InputDecoration(labelText: 'Data Visita *', prefixIcon: Icon(Icons.calendar_today)), readOnly: true, onTap: () => _selectVisitaDate(context), validator: (v) => (v == null || v.isEmpty) ? 'Obbligatorio' : null),
            const SizedBox(height: 16),

            // MATERIA (Torna al comportamento standard ma sicuro)
            DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedMateria,
                decoration: const InputDecoration(labelText: 'Materia *', border: OutlineInputBorder()),
                items: _materie.map((m) => DropdownMenuItem(value: m, child: Text(m, softWrap: true, maxLines: 2))).toList(),
                onChanged: (v) => setState(() => _selectedMateria = v),
                validator: (v) => v == null ? 'Obbligatorio' : null
            ),
            const SizedBox(height: 16),

            // SPECIE
            DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedSpecie,
                decoration: const InputDecoration(labelText: 'Specie *', border: OutlineInputBorder()),
                items: _speciesIcons.keys.map((s) => DropdownMenuItem(
                    value: s,
                    child: Row(
                        children: [
                          FaIcon(_speciesIcons[s], size: 20, color: const Color(0xFF1B5E20)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(s, softWrap: true))
                        ]
                    )
                )).toList(),
                onChanged: (v) => setState(() { _selectedSpecie = v; if(v!=null && !_specieClassyfarm.contains(v)) _selectedTipoVisita='Visita Caso Singolo'; }),
                validator: (v) => v == null ? 'Obbligatorio' : null
            ),
            const SizedBox(height: 16),

            TextFormField(controller: _patientIdController, decoration: const InputDecoration(labelText: 'ID / Matricola Paziente o Gruppo *', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Obbligatorio' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _patientNameController, decoration: const InputDecoration(labelText: 'Nome Paziente', border: OutlineInputBorder())),
            const SizedBox(height: 16),

            // LUOGO
            DropdownButtonFormField<String>(
                isExpanded: true,
                value: _selectedLuogo,
                decoration: const InputDecoration(labelText: 'Luogo della Visita *', border: OutlineInputBorder()),
                items: _luoghi.map((l) => DropdownMenuItem(value: l, child: Text(l, softWrap: true, maxLines: 2))).toList(),
                onChanged: (v) => setState(() => _selectedLuogo = v),
                validator: (v) => v == null ? 'Obbligatorio' : null
            ),

            if(_selectedLuogo == 'Altro') ...[
              const SizedBox(height: 16),
              TextFormField(controller: _luogoAltroController, decoration: const InputDecoration(labelText: 'Specifica Luogo *', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Obbligatorio' : null),
            ],

            const SizedBox(height: 16),
            TextFormField(controller: _motivoVisitaController, decoration: const InputDecoration(labelText: 'Motivo della Visita / Titolo Caso *', border: OutlineInputBorder()), validator: (v) => v!.isEmpty ? 'Obbligatorio' : null),

            // TIPO VISITA (Il più critico per overflow. Ho accorciato le label mantendo il senso intatto e reso il testo wrap)
            if (showTipoVisita) Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedTipoVisita,
                    decoration: const InputDecoration(labelText: 'Bivio Percorso / Tipo *', border: OutlineInputBorder()),
                    items: [
                      'Visita Caso Singolo',
                      'Classyfarm (Benessere Mandria)', // <--- Testo accorciato e più chiaro
                      'Profilassi/Intervento di Massa'  // <--- Testo accorciato
                    ].map((t) => DropdownMenuItem(
                        value: t == 'Classyfarm (Benessere Mandria)' ? 'Valutazione Mandria (Classyfarm)'
                            : t == 'Profilassi/Intervento di Massa' ? 'Intervento/Profilassi di Mandria'
                            : t,
                        enabled: (t == 'Classyfarm (Benessere Mandria)') ? (_selectedSpecie!=null && _specieClassyfarm.contains(_selectedSpecie!)) : true,
                        child: Text(
                            t,
                            softWrap: true,
                            maxLines: 2,
                            style: TextStyle(
                                fontSize: 14,
                                color: (t == 'Classyfarm (Benessere Mandria)' && !(_selectedSpecie!=null && _specieClassyfarm.contains(_selectedSpecie!))) ? Colors.grey : Colors.black
                            )
                        )
                    )).toList(),
                    onChanged: (v) => setState(() => _selectedTipoVisita = v)
                )
            ),

            const SizedBox(height: 24),
            TextFormField(controller: _sintomatologiaController, decoration: const InputDecoration(labelText: 'Sintomatologia Rilevata', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _inizioSintomiController, decoration: const InputDecoration(labelText: 'Inizio dei Sintomi', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _progressioneSintomiController, decoration: const InputDecoration(labelText: 'Progressione dei Sintomi', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _trattamentiController, decoration: const InputDecoration(labelText: 'Trattamenti Pregressi Effettuati', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _rispostaTrattamentiController, decoration: const InputDecoration(labelText: 'Risposta ai Trattamenti', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _storiaRecenteController, decoration: const InputDecoration(labelText: 'Storia Recente / Anamnesi Ambientale', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextFormField(controller: _noteAnamnesticheController, decoration: const InputDecoration(labelText: 'Note Anamnestiche Libere', border: OutlineInputBorder()), maxLines: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildEogChecklistPage(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Form(
        key: _eogFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pagina 2: Esame Obiettivo Generale', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: primaryGreen)),
            const SizedBox(height: 24),
            _TextInputItem(controller: _tempController, label: 'Temperatura (°C)', keyboard: TextInputType.number),
            _TextInputItem(controller: _fcController, label: 'Freq. Cardiaca (bpm)', keyboard: TextInputType.number),
            _TextInputItem(controller: _frController, label: 'Freq. Respiratoria (apm)', keyboard: TextInputType.number),
            _TextInputItem(controller: _bcsController, label: 'BCS (1-5 o 1-9)'),
            _TextInputItem(controller: _trcController, label: 'TRC (sec)'),
            _TextInputItem(controller: _mucoseController, label: 'Mucose'),
            _TextInputItem(controller: _plicaController, label: 'Plica Cutanea'),
            const Divider(),
            Text('Stato Generale', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryGreen)),
            _TextInputItem(controller: _eogStatoSensorioController, label: 'Stato Sensorio'),
            _TextInputItem(controller: _eogAtteggiamentoController, label: 'Atteggiamento'),
            _TextInputItem(controller: _eogAndaturaController, label: 'Andatura'),
            _TextInputItem(controller: _eogNoteDistanzaController, label: 'Note a Distanza'),
            const Divider(),
            Text('Tegumento', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryGreen)),
            _TextInputItem(controller: _eogIntegritaController, label: 'Integrità Cute'),
            _TextInputItem(controller: _eogMantelloController, label: 'Mantello'),
            _TextInputItem(controller: _eogEctoparassitiController, label: 'Ectoparassiti'),
            const Divider(),
            Text('Linfonodi Esplorati', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryGreen)),
            _TextInputItem(controller: _eogLinfMandibolariController, label: 'Mandibolari'),
            _TextInputItem(controller: _eogLinfPrescapolariController, label: 'Prescapolari'),
            _TextInputItem(controller: _eogLinfPopliteiController, label: 'Poplitei'),
            _TextInputItem(controller: _eogLinfRetromandibolariController, label: 'Retromandibolari'),
            _TextInputItem(controller: _eogLinfPrecruraliController, label: 'Precrurali'),
            _TextInputItem(controller: _eogLinfSopramammariController, label: 'Sopramammari'),
            const Divider(),
            Text('Funzioni Organiche', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryGreen)),
            _TextInputItem(controller: _eogAppetitoController, label: 'Appetito/Rumine'),
            _TextInputItem(controller: _eogSeteController, label: 'Sete'),
            _TextInputItem(controller: _eogDefecazioneController, label: 'Defecazione'),
            _TextInputItem(controller: _eogMinzioneController, label: 'Minzione'),
            const Divider(),
            _TextInputItem(controller: _eogNoteFinaliController, label: 'Note EOG', maxLines: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildClassyfarmLaunchPage(BuildContext context) {
    if (_selectedSpecie == null || !_specieClassyfarm.contains(_selectedSpecie!)) return Container();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FontAwesomeIcons.clipboardCheck, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            const Text('Checklist Benessere (Classyfarm)', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(_classyfarmData == null ? 'Nessuna valutazione inserita.' : 'Valutazione completata.', style: TextStyle(color: _classyfarmData == null ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: Text(_classyfarmData == null ? 'COMPILA CHECKLIST' : 'MODIFICA VALUTAZIONE'),
              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => ClassyfarmPage(initialData: _classyfarmData)));
                if (result != null) setState(() { _classyfarmData = result; });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterventoPage(BuildContext context) {
    if (_selectedSpecie == null) return Container();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FontAwesomeIcons.syringe, size: 80, color: Colors.blueAccent),
            const SizedBox(height: 24),
            const Text('Dati Intervento Mandria', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            if (_interventoData != null && _interventoData!.isNotEmpty)
              const Text('Dati inseriti correttamente.', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))
            else
              const Text('Nessun dato inserito.', style: TextStyle(color: Colors.red)),

            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('INSERISCI DATI INTERVENTO'),
              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => InterventoPage(initialData: _interventoData)));
                if (result != null && result is Map<String, dynamic>) {
                  setState(() { _interventoData = result; });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEopSelectionMenu(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pagina 5: Esami Obiettivi Particolari', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: primaryGreen)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 16.0), child: Text('Seleziona gli apparati esaminati:', style: TextStyle(fontSize: 16, color: Colors.grey))),

          _buildEopButton(
              context: context,
              title: 'Cardiocircolatorio',
              icon: FontAwesomeIcons.heartPulse,
              isCompleted: _isEopCardioCompleted,
              onTap: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopCardioPage(initialData: _eopCardioData)));
                if (result != null) {
                  setState(() {
                    _isEopCardioCompleted = true;
                    if (result is Map<String, dynamic>) _eopCardioData = result;
                  });
                }
              }
          ),

          _buildEopButton(context: context, title: 'Respiratorio', icon: FontAwesomeIcons.lungs, isCompleted: _isEopRespCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopRespiratorioPage(specie: _selectedSpecie ?? 'Generale', initialData: _eopRespData))); if (res != null) setState(() { _isEopRespCompleted = true; if(res is Map<String, dynamic>) _eopRespData = res; }); }),
          _buildEopButton(context: context, title: 'Digerente', icon: FontAwesomeIcons.bowlFood, isCompleted: _isEopDigCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopDigerentePage(specie: _selectedSpecie ?? 'Generale', initialData: _eopDigData))); if (res != null) setState(() { _isEopDigCompleted = true; if(res is Map<String, dynamic>) _eopDigData = res; }); }),
          _buildEopButton(context: context, title: 'Urinario', icon: FontAwesomeIcons.flask, isCompleted: _isEopUrinarioCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopUrinarioPage(initialData: _eopUrinarioData))); if (res != null) setState(() { _isEopUrinarioCompleted = true; if(res is Map<String, dynamic>) _eopUrinarioData = res; }); }),
          _buildEopButton(context: context, title: 'Nervoso', icon: FontAwesomeIcons.brain, isCompleted: _isEopNervCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopNervosoPage(initialData: _eopNervData))); if (res != null) setState(() { _isEopNervCompleted = true; if(res is Map<String, dynamic>) _eopNervData = res; }); }),
          _buildEopButton(context: context, title: 'Endocrino', icon: FontAwesomeIcons.shieldHalved, isCompleted: _isEopEndoCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopEndocrinoPage(initialData: _eopEndoData))); if (res != null) setState(() { _isEopEndoCompleted = true; if(res is Map<String, dynamic>) _eopEndoData = res; }); }),

          const Divider(),

          _buildEopButton(context: context, title: 'Locomotore / Zoppie', icon: FontAwesomeIcons.bone, isCompleted: _isEopMuscScheletricoCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopMuscoloscheletricoPage(initialData: _eopMuscScheletricoData))); if (res != null) setState(() { _isEopMuscScheletricoCompleted = true; if(res is Map<String, dynamic>) _eopMuscScheletricoData = res; }); }),
          _buildEopButton(context: context, title: 'Oftalmico', icon: FontAwesomeIcons.eye, isCompleted: _isEopOftalmicoCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopOftalmicoPage(initialData: _eopOftalmicoData))); if (res != null) setState(() { _isEopOftalmicoCompleted = true; if(res is Map<String, dynamic>) _eopOftalmicoData = res; }); }),
          _buildEopButton(context: context, title: 'Genitale', icon: FontAwesomeIcons.venusMars, isCompleted: _isEopGenitaleCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopGenitalePage(initialData: _eopGenitaleData))); if (res != null) setState(() { _isEopGenitaleCompleted = true; if(res is Map<String, dynamic>) _eopGenitaleData = res; }); }),
          _buildEopButton(context: context, title: 'Tegumentario', icon: FontAwesomeIcons.handDots, isCompleted: _isEopTegumentarioCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopTegumentarioPage(initialData: _eopTegumentarioData))); if (res != null) setState(() { _isEopTegumentarioCompleted = true; if(res is Map<String, dynamic>) _eopTegumentarioData = res; }); }),
          _buildEopButton(context: context, title: 'Ematopoietico', icon: FontAwesomeIcons.droplet, isCompleted: _isEopEmatopoieticoCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopEmatopoieticoPage(initialData: _eopEmatopoieticoData))); if (res != null) setState(() { _isEopEmatopoieticoCompleted = true; if(res is Map<String, dynamic>) _eopEmatopoieticoData = res; }); }),
          _buildEopButton(context: context, title: 'Muscolare', icon: FontAwesomeIcons.dumbbell, isCompleted: _isEopMuscolareCompleted, onTap: () async { final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopMuscolarePage(initialData: _eopMuscolareData))); if (res != null) setState(() { _isEopMuscolareCompleted = true; if(res is Map<String, dynamic>) _eopMuscolareData = res; }); }),
        ],
      ),
    );
  }

  Widget _buildCollateraliLaunchPage(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FontAwesomeIcons.microscope, size: 80, color: primaryGreen),
            const SizedBox(height: 24),
            const Text('Esami Collaterali & Referti', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(_isCollateraliCompleted ? 'Dati diagnostici salvati.' : 'Nessun esame inserito.', style: TextStyle(color: _isCollateraliCompleted ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: Text(_isCollateraliCompleted ? 'MODIFICA ESAMI' : 'AGGIUNGI ESAMI E FOTO'),
              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopCollateraliPage(initialData: _collateraliData.isEmpty ? null : _collateraliData)));
                if (result != null) setState(() { _collateraliData = result; _isCollateraliCompleted = true; });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDiagnosiLaunchPage(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FontAwesomeIcons.fileSignature, size: 80, color: primaryGreen),
            const SizedBox(height: 24),
            const Text('Diagnosi Finale e Refertazione', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Text(_isDiagnosiCompleted ? 'Pronto per l\'invio.' : 'Manca la diagnosi conclusiva.', style: TextStyle(color: _isDiagnosiCompleted ? Colors.green : Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: Text(_isDiagnosiCompleted ? 'MODIFICA DIAGNOSI E TERAPIA' : 'COMPILA REFERTO E DIAGNOSI'),
              style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (context) => EopDiagnosiPage(initialData: _diagnosiData.isEmpty ? null : _diagnosiData)));
                if (result != null) setState(() { _diagnosiData = result; _isDiagnosiCompleted = true; });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryPanel() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0),
          child: Row(
            children: [
              Icon(Icons.folder_shared, color: Colors.blueGrey, size: 24),
              SizedBox(width: 8),
              Text("Casi Clinici Salvati (Caselog)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('caselogs')
                .where('studentId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text("Errore: ${snapshot.error}"));
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

              final docs = snapshot.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                    child: const Text("Nessun caso clinico ancora presente nel tuo Caselog.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  ),
                );
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final Map<String, dynamic> rawData = doc.data() as Map<String, dynamic>;
                  final String currentStatus = rawData['status'] ?? 'Inviato';

                  String dateString = rawData['date'] ?? '';
                  if (dateString.isEmpty && rawData['dataVisita'] != null) {
                    dateString = DateFormat('dd/MM/yyyy').format((rawData['dataVisita'] as Timestamp).toDate());
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ExpansionTile(
                      leading: CircleAvatar(
                        backgroundColor: currentStatus == 'Bozza' ? Colors.blue.shade50 : const Color(0xFFE8F5E9),
                        child: Icon(Icons.pets, color: currentStatus == 'Bozza' ? Colors.blue : const Color(0xFF008240)),
                      ),
                      title: Text(rawData['procedureName'] ?? 'Caso Clinico', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text("Data: $dateString | Specie: ${rawData['specie'] ?? 'N/D'}", style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: currentStatus == 'Bozza' ? Colors.blue.shade100 : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          currentStatus.toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: currentStatus == 'Bozza' ? Colors.blue.shade800 : Colors.green.shade800),
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey.shade200),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Divider(),
                              const SizedBox(height: 8),
                              _buildDetailHistoryRow("Materia / Sotto-settore", rawData['materia'] ?? rawData['subArea'] ?? 'N/D'),
                              _buildDetailHistoryRow("ID Paziente", rawData['patientId'] ?? 'N/D'),
                              _buildDetailHistoryRow("Luogo Visita", rawData['luogo'] ?? rawData['location'] ?? 'N/D'),
                              _buildDetailHistoryRow("Tipo Attività", rawData['tipoVisita'] ?? 'Visita Caso Singolo'),

                              if (rawData['diagnosi_terapia'] != null) ...[
                                _buildDetailHistoryRow("Diagnosi Libera", rawData['diagnosi_terapia']['diagnosiLibera'] ?? 'N/D'),
                                _buildDetailHistoryRow("Terapia di Base", rawData['diagnosi_terapia']['terapia'] ?? 'N/D'),
                              ],

                              const SizedBox(height: 12),
                              const Text("Referto Clinico Finale Esteso:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
                              const SizedBox(height: 4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                                child: Text(rawData['diagnosi_terapia']?['refertoFinale'] ?? rawData['description'] ?? 'Nessun referto inserito.', style: const TextStyle(fontSize: 12, height: 1.4)),
                              ),

                              if (currentStatus == 'Bozza' || currentStatus == 'Da Revisionare') ...[
                                const SizedBox(height: 16),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _loadCaseIntoWizard(doc),
                                    icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                                    label: Text(currentStatus == 'Bozza' ? "Modifica Bozza" : "Correggi e Reinvia", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: currentStatus == 'Bozza' ? Colors.blue.shade700 : Colors.orange.shade700,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    ),
                                  ),
                                ),
                              ],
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
        )
      ],
    );
  }

  Widget _buildDetailHistoryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          Expanded(child: Text(value, style: TextStyle(color: Colors.grey.shade700, fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildEopButton({required BuildContext context, required String title, required IconData icon, required bool isCompleted, required VoidCallback onTap}) {
    final Color color = isCompleted ? Colors.green.shade700 : primaryGreen;
    return Card(
      elevation: 2.0,
      margin: const EdgeInsets.only(bottom: 12.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: FaIcon(icon, color: color, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(isCompleted ? 'Compilato' : 'Da compilare', style: TextStyle(color: isCompleted ? Colors.green : Colors.grey)),
        trailing: Icon(isCompleted ? Icons.check_circle : Icons.arrow_forward_ios, color: color),
        onTap: onTap,
      ),
    );
  }
}

class _TextInputItem extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final TextInputType? keyboard;
  final int maxLines;
  const _TextInputItem({required this.label, this.controller, this.keyboard, this.maxLines = 1});
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: TextFormField(controller: controller, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), alignLabelWithHint: maxLines > 1), keyboardType: keyboard, maxLines: maxLines));
  }
}