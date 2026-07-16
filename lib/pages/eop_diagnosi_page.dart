import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Importazione del Servizio Snomed
import 'snomed_service.dart';

class EopDiagnosiPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const EopDiagnosiPage({super.key, this.initialData});

  @override
  State<EopDiagnosiPage> createState() => _EopDiagnosiPageState();
}

class _EopDiagnosiPageState extends State<EopDiagnosiPage> {
  final _formKey = GlobalKey<FormState>();

  final _diagnosiLiberaController = TextEditingController();
  final _terapiaController = TextEditingController();
  final _refertoFinaleController = TextEditingController();
  final _dataDimissioneController = TextEditingController();

  String? _selectedDiagnosiCodificata;
  bool _isRicoverato = false;
  DateTime? _selectedDimissioneDate;

  bool _isLoadingSnomed = true;
  List<SnomedTerm> _allSnomedTerms = [];

  @override
  void initState() {
    super.initState();
    _initSnomed();

    if (widget.initialData != null) {
      _selectedDiagnosiCodificata = widget.initialData!['diagnosiCodificata'];
      _diagnosiLiberaController.text = widget.initialData!['diagnosiLibera'] ?? '';
      _terapiaController.text = widget.initialData!['terapia'] ?? '';
      _refertoFinaleController.text = widget.initialData!['refertoFinale'] ?? '';

      final ricovero = widget.initialData!['ricovero'] as Map<String, dynamic>? ?? {};
      _isRicoverato = ricovero['isRicoverato'] ?? false;
      if (ricovero['dataDimissione'] != null) {
        _selectedDimissioneDate = ricovero['dataDimissione'] is Timestamp
            ? (ricovero['dataDimissione'] as Timestamp).toDate()
            : ricovero['dataDimissione'] as DateTime;
        _dataDimissioneController.text = DateFormat('dd/MM/yyyy').format(_selectedDimissioneDate!);
      }
    }
  }

  Future<void> _initSnomed() async {
    _allSnomedTerms = await SnomedService.getTerms('');
    if (mounted) {
      setState(() {
        _isLoadingSnomed = false;
      });
    }
  }

  @override
  void dispose() {
    _diagnosiLiberaController.dispose();
    _terapiaController.dispose();
    _refertoFinaleController.dispose();
    _dataDimissioneController.dispose();
    super.dispose();
  }

  Future<void> _selectDimissioneDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDimissioneDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDimissioneDate = picked;
        _dataDimissioneController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  void _saveDiagnosi() {
    if (!_formKey.currentState!.validate()) return;

    final Map<String, dynamic> result = {
      'diagnosiCodificata': _selectedDiagnosiCodificata,
      'diagnosiLibera': _diagnosiLiberaController.text.trim(),
      'terapia': _terapiaController.text.trim(),
      'refertoFinale': _refertoFinaleController.text.trim(),
      'ricovero': {
        'isRicoverato': _isRicoverato,
        'dataDimissione': _selectedDimissioneDate,
      }
    };
    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EOP - Diagnosi e Terapia'),
        backgroundColor: const Color(0xFF008240),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pagina 7: Conclusione & Diagnosi',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF008240),
                    ),
                  ),
                  const SizedBox(height: 24),

                  const _SectionHeader(title: 'Sospetto Diagnostico (SNOMED-CT) *'),
                  const Text(
                    "Usa la terminologia ufficiale. Il database potrebbe richiedere qualche secondo per scaricarsi.",
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 12),

                  _isLoadingSnomed
                      ? const Center(child: CircularProgressIndicator())
                      : Autocomplete<SnomedTerm>(
                    initialValue: TextEditingValue(
                        text: _selectedDiagnosiCodificata != null
                            ? SnomedService.getTermName(_selectedDiagnosiCodificata!)
                            : ''
                    ),
                    displayStringForOption: (SnomedTerm option) => option.term,
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<SnomedTerm>.empty();
                      }
                      return _allSnomedTerms.where((SnomedTerm option) {
                        return option.term.toLowerCase().contains(textEditingValue.text.toLowerCase()) ||
                            option.code.contains(textEditingValue.text);
                      });
                    },
                    onSelected: (SnomedTerm selection) {
                      setState(() {
                        _selectedDiagnosiCodificata = selection.code;
                      });
                    },
                    fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                      return TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: 'Cerca per nome patologia o codice...',
                            prefixIcon: const Icon(Icons.search),
                            border: const OutlineInputBorder(),
                            suffixIcon: _selectedDiagnosiCodificata != null
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : null,
                          ),
                          validator: (value) => _selectedDiagnosiCodificata == null ? 'Obbligatorio selezionare un codice valido dalla lista' : null,
                          onChanged: (val) {
                            if (val.isEmpty) setState(() => _selectedDiagnosiCodificata = null);
                          }
                      );
                    },
                    optionsViewBuilder: (context, onSelected, options) {
                      return Align(
                        alignment: Alignment.topLeft,
                        child: Material(
                          elevation: 4.0,
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                                maxHeight: 250,
                                maxWidth: MediaQuery.of(context).size.width > 800 ? 800 : MediaQuery.of(context).size.width - 48
                            ),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              shrinkWrap: true,
                              itemCount: options.length,
                              itemBuilder: (BuildContext context, int index) {
                                final SnomedTerm option = options.elementAt(index);
                                return ListTile(
                                  title: Text(option.term, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('SNOMED Code: ${option.code}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  onTap: () {
                                    onSelected(option);
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  const _SectionHeader(title: 'Diagnosi Libera & Terapia Base'),
                  _TextInputItem(
                      controller: _diagnosiLiberaController,
                      label: 'Dettagli liberi (es. Frattura spiroide esposta radio dx)',
                      maxLines: 3
                  ),
                  const SizedBox(height: 12),

                  _TextInputItem(
                      controller: _terapiaController,
                      label: 'Trattamento e Terapia Impostata',
                      maxLines: 4
                  ),
                  const SizedBox(height: 24),

                  const _SectionHeader(title: 'Gestione Degenza'),
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12)
                    ),
                    child: SwitchListTile(
                      title: const Text('Il paziente necessita di Ricovero?', style: TextStyle(fontWeight: FontWeight.bold)),
                      value: _isRicoverato,
                      onChanged: (bool val) {
                        setState(() {
                          _isRicoverato = val;
                          if (!val) {
                            _selectedDimissioneDate = null;
                            _dataDimissioneController.clear();
                          }
                        });
                      },
                      secondary: Icon(
                        _isRicoverato ? Icons.local_hospital : Icons.local_hospital_outlined,
                        color: const Color(0xFF008240),
                      ),
                      activeColor: const Color(0xFF008240),
                    ),
                  ),
                  if (_isRicoverato)
                    Padding(
                      padding: const EdgeInsets.only(top: 16.0),
                      child: TextFormField(
                        controller: _dataDimissioneController,
                        decoration: const InputDecoration(
                          labelText: 'Data Dimissione Prevista',
                          prefixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(),
                        ),
                        readOnly: true,
                        onTap: () => _selectDimissioneDate(context),
                      ),
                    ),
                  const SizedBox(height: 32),

                  const _SectionHeader(title: 'Referto Esteso (Finale)'),
                  const Text(
                    "Questo testo verrà sincronizzato integralmente sulla dashboard del docente che firmerà e validerà il caso.",
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  _TextInputItem(
                      controller: _refertoFinaleController,
                      label: 'Referto Clinico Ufficiale',
                      maxLines: 8
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.save, color: Colors.white),
                      label: const Text('SALVA SCHEDA E TORNA AL MENU', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF008240),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                      ),
                      onPressed: _saveDiagnosi,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: const Color(0xFF2E7D32),
            ),
          ),
          const Divider(thickness: 1.5),
        ],
      ),
    );
  }
}

class _TextInputItem extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final int maxLines;

  const _TextInputItem({required this.label, this.controller, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: maxLines > 1,
          border: const OutlineInputBorder(),
        ),
        maxLines: maxLines,
      ),
    );
  }
}