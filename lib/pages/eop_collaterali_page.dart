import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';

class EopCollateraliPage extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const EopCollateraliPage({super.key, this.initialData});

  @override
  State<EopCollateraliPage> createState() => _EopCollateraliPageState();
}

class _EopCollateraliPageState extends State<EopCollateraliPage> {
  final _formKey = GlobalKey<FormState>();
  final _refertoManualeController = TextEditingController();

  // --- GESTIONE FOTOCAMERA E FILE ---
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _imageFiles = [];
  final List<PlatformFile> _documentFiles = []; // Lista per PDF
  bool _isAnonymityConfirmed = false; // Spunta GDPR obbligatoria

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _refertoManualeController.text = widget.initialData!['refertoManuale'] ?? '';
      _isAnonymityConfirmed = widget.initialData!['isAnonymityConfirmed'] ?? false;
    }
  }

  @override
  void dispose() {
    _refertoManualeController.dispose();
    super.dispose();
  }

  // Metodo per scattare una foto dal vivo
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );
      if (photo != null) {
        setState(() {
          _imageFiles.add(photo);
        });
      }
    } catch (e) {
      _showError('Errore nell\'apertura della fotocamera.');
    }
  }

  // Metodo per scegliere dalla galleria
  Future<void> _pickFromGallery() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        imageQuality: 70,
      );
      if (images.isNotEmpty) {
        setState(() {
          _imageFiles.addAll(images);
        });
      }
    } catch (e) {
      _showError('Errore nell\'apertura della galleria.');
    }
  }

  // NUOVO METODO: Caricamento PDF e Documenti (Sintassi Aggiornata v11)
  Future<void> _pickDocument() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles( // <-- rimosso ".platform"
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
        allowMultiple: true,
      );

      if (result != null) {
        setState(() {
          _documentFiles.addAll(result.files);
        });
      }
    } catch (e) {
      _showError('Errore durante l\'apertura dei documenti.');
    }
  }

  void _removeDocument(int index) {
    setState(() {
      _documentFiles.removeAt(index);
    });
  }

  void _removeImage(int index) {
    setState(() {
      _imageFiles.removeAt(index);
    });
  }

  void _showError(String msg) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
    }
  }

  void _saveEopCollaterali() {
    if ((_imageFiles.isNotEmpty || _documentFiles.isNotEmpty) && !_isAnonymityConfirmed) {
      _showError("Devi confermare l'anonimato dei file prima di salvare.");
      return;
    }

    Map<String, dynamic> result = {
      'refertoManuale': _refertoManualeController.text.trim(),
      'isAnonymityConfirmed': _isAnonymityConfirmed,
      'localImagePaths': _imageFiles.map((f) => f.path).toList(),
      'localDocumentPaths': _documentFiles.map((f) => f.path).toList(), // Salviamo anche i path dei documenti
    };

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EOP - Esami Collaterali'),
        backgroundColor: const Color(0xFF008240),
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pagina 6: Diagnostica e Referti',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF008240),
                    ),
                  ),
                  const SizedBox(height: 24),

                  const _SectionHeader(title: 'Allegati Fotografici e Documentali'),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                        'Carica foto o referti (PDF) per il caso clinico. Su Web/PC, cliccando "Galleria" o "PDF" si aprirà l\'Esplora Risorse del computer.',
                        style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4)
                    ),
                  ),
                  const SizedBox(height: 16),

                  // TRE BOTTONI ALLINEATI
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        icon: const FaIcon(FontAwesomeIcons.camera, size: 18),
                        label: const Text('Fotocamera'),
                        onPressed: _takePhoto,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF008240),
                          side: const BorderSide(color: Color(0xFF008240)),
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const FaIcon(FontAwesomeIcons.images, size: 18),
                        label: const Text('Galleria'),
                        onPressed: _pickFromGallery,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF008240),
                          side: const BorderSide(color: Color(0xFF008240)),
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                        ),
                      ),
                      OutlinedButton.icon(
                        icon: const FaIcon(FontAwesomeIcons.filePdf, size: 18),
                        label: const Text('Carica PDF'),
                        onPressed: _pickDocument,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue.shade700,
                          side: BorderSide(color: Colors.blue.shade700),
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // GRIGLIA IMMAGINI
                  if (_imageFiles.isNotEmpty) ...[
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemCount: _imageFiles.length,
                      itemBuilder: (context, index) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(_imageFiles[index].path), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                            ),
                            Positioned(
                              top: -5,
                              right: -5,
                              child: IconButton(
                                icon: const CircleAvatar(backgroundColor: Colors.red, radius: 12, child: Icon(Icons.close, size: 14, color: Colors.white)),
                                onPressed: () => _removeImage(index),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // LISTA DOCUMENTI/PDF
                  if (_documentFiles.isNotEmpty) ...[
                    const Text("Documenti allegati:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blueGrey)),
                    const SizedBox(height: 8),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _documentFiles.length,
                      itemBuilder: (context, index) {
                        return Card(
                          color: Colors.blue.shade50,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.blue.shade200)),
                          child: ListTile(
                            leading: const Icon(FontAwesomeIcons.filePdf, color: Colors.blue),
                            title: Text(_documentFiles[index].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () => _removeDocument(index),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // SPUNTA PRIVACY
                  if (_imageFiles.isNotEmpty || _documentFiles.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.amber.shade200)),
                      child: CheckboxListTile(
                        title: const Text("Anonimato e Privacy (GDPR) *", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFB45309))),
                        subtitle: const Text("Dichiaro di aver rimosso o oscurato nomi e riferimenti del proprietario da questi file.", style: TextStyle(fontSize: 12)),
                        value: _isAnonymityConfirmed,
                        activeColor: Colors.amber.shade800,
                        onChanged: (bool? val) => setState(() => _isAnonymityConfirmed = val ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  const _SectionHeader(title: 'Refertazione Manuale e Note'),
                  _TextInputItem(
                      controller: _refertoManualeController,
                      label: 'Trascrivi appunti di diagnostica (es. Emocromo, Eco, Rx)',
                      subLabel: 'Es. Ecografia TFAST: assenza di versamento pleurico...',
                      maxLines: 8
                  ),

                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.check, color: Colors.white),
                      label: const Text('SALVA DATI E TORNA AL MENU', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF008240), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: _saveEopCollaterali,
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
          Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF2E7D32))),
          const Divider(thickness: 1.5),
        ],
      ),
    );
  }
}

class _TextInputItem extends StatelessWidget {
  final TextEditingController? controller;
  final String label;
  final String? subLabel;
  final int maxLines;
  const _TextInputItem({required this.label, this.controller, this.subLabel, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(labelText: label, helperText: subLabel, helperStyle: TextStyle(color: Colors.grey.shade600, fontStyle: FontStyle.italic), alignLabelWithHint: maxLines > 1, border: const OutlineInputBorder()),
        maxLines: maxLines,
      ),
    );
  }
}