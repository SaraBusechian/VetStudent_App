import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UploadDiagrammaPage extends StatefulWidget {
  const UploadDiagrammaPage({super.key});

  @override
  State<UploadDiagrammaPage> createState() => _UploadDiagrammaPageState();
}

class _UploadDiagrammaPageState extends State<UploadDiagrammaPage> {
  XFile? _selectedImage; // Usiamo XFile che è compatibile sia con Web che con Mobile
  final ImagePicker _picker = ImagePicker();
  final _noteController = TextEditingController();
  bool _isUploading = false;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  // Funzione unificata per scattare da Webcam o scegliere file da PC/Galleria
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (photo != null) {
        // Su Web non possiamo calcolare facilmente i byte prima di leggere il file,
        // quindi ci fidiamo della selezione e la carichiamo nell'anteprima
        setState(() => _selectedImage = photo);
      }
    } catch (e) {
      _showError("Errore durante l'apertura del file o della fotocamera.");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  Future<void> _uploadDiagram() async {
    if (_selectedImage == null) return;
    setState(() => _isUploading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final ref = FirebaseStorage.instance.ref().child('diagrammi_studenti/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg');

      // LOGICA DIFFERENZIATA: Web vs Mobile
      if (kIsWeb) {
        // Sul Web dobbiamo caricare l'immagine come stream di Byte
        await ref.putData(await _selectedImage!.readAsBytes());
      } else {
        // Sul Mobile possiamo caricare il file fisico
        await ref.putFile(File(_selectedImage!.path));
      }

      final url = await ref.getDownloadURL();

      // Salvataggio record con nota
      await FirebaseFirestore.instance.collection('student_diagrams').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'imageUrl': url,
        'note': _noteController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'In revisione', // Lo troveranno i docenti in bacheca
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Schema inviato con successo!'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      _showError("Errore caricamento: $e");
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Carica Schema/Mappa"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "Carica o fotografa il tuo diagramma di flusso. Verrà inviato ai docenti per una revisione e potrai usarlo come strumento compensativo.",
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  const SizedBox(height: 24),

                  // Pulsanti di Selezione (Webcam vs File Explorer)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text("Fotocamera / Webcam"),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: primaryGreen,
                            side: BorderSide(color: primaryGreen),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _pickImage(ImageSource.gallery),
                          icon: const Icon(Icons.folder),
                          label: const Text("Carica File dal PC"),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            foregroundColor: Colors.blue.shade700,
                            side: BorderSide(color: Colors.blue.shade700),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Anteprima Immagine
                  Container(
                    height: 350,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300, width: 2),
                    ),
                    child: _selectedImage == null
                        ? const Center(
                      child: Text("Nessuna immagine selezionata", style: TextStyle(color: Colors.grey)),
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      // Rendering differenziato tra Web (Network) e Mobile (File)
                      child: kIsWeb
                          ? Image.network(_selectedImage!.path, fit: BoxFit.contain)
                          : Image.file(File(_selectedImage!.path), fit: BoxFit.contain),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Nota Testuale
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Aggiungi note per il docente (Opzionale)',
                      hintText: 'Es. Ho un dubbio sulla correlazione tra i farmaci nel ramo destro...',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.edit_note),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    maxLines: 4,
                  ),

                  const SizedBox(height: 32),

                  // Bottone Invio
                  SizedBox(
                    height: 55,
                    child: ElevatedButton.icon(
                      icon: _isUploading
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Icon(Icons.send),
                      label: Text(_isUploading ? 'INVIO IN CORSO...' : 'INVIA AI DOCENTI', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _selectedImage == null || _isUploading ? null : _uploadDiagram,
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
}