import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'student_quiz_page.dart'; // Import relativo corretto

enum QrScannerMode { presenze, quiz }

class QrScannerPage extends StatefulWidget {
  final QrScannerMode mode;
  const QrScannerPage({super.key, required this.mode});

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  final MobileScannerController _scannerController = MobileScannerController();
  bool _isProcessing = false;
  final Color primaryGreen = const Color(0xFF008240); // Colore istituzionale aggiornato

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;

    if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
      setState(() => _isProcessing = true);
      String code = barcodes.first.rawValue!;
      _processCode(code);
    }
  }

  Future<void> _processCode(String code) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showError("Utente non autenticato.");
      return;
    }

    try {
      if (code.startsWith('QUIZ_')) {
        String quizId = code.replaceFirst('QUIZ_', '');
        _scannerController.stop();
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => StudentQuizPage(quizId: quizId)));
      } else {
        // Logica Registrazione Presenza standard
        final lessonDoc = await FirebaseFirestore.instance.collection('lezioni').doc(code).get();

        if (lessonDoc.exists) {
          final data = lessonDoc.data()!;
          if (data['isActive'] == true) {
            await FirebaseFirestore.instance.collection('presenze').add({
              'lessonId': code,
              'studentId': user.uid,
              'studentEmail': user.email,
              'timestamp': FieldValue.serverTimestamp(),
            });
            _showSuccess("Presenza registrata con successo!");
          } else {
            _showError("Questo codice QR non è più attivo.");
          }
        } else {
          _showError("Codice QR non valido o lezione non trovata.");
        }
      }
    } catch (e) {
      _showError("Errore durante l'elaborazione del codice.");
    }
  }

  void _showSuccess(String msg) {
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          icon: Icon(Icons.check_circle, color: primaryGreen, size: 50),
          title: const Text("Ottimo!"),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Torna alla dashboard
              },
              child: Text("OK", style: TextStyle(color: primaryGreen)),
            )
          ],
        ),
      );
    }
  }

  void _showError(String msg) {
    if (mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.error_outline, color: Colors.red, size: 50),
          title: const Text("Errore"),
          content: Text(msg),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _isProcessing = false); // Riprende la scansione
              },
              child: const Text("RIPROVA", style: TextStyle(color: Colors.red)),
            )
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scanner Universale'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(controller: _scannerController, onDetect: _onDetect),
          Center(
            child: Container(
              width: 250, height: 250,
              decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 4),
                  borderRadius: BorderRadius.circular(16)
              ),
            ),
          ),
          Positioned(
            bottom: 40, left: 0, right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20)),
                child: const Text("Inquadra il QR Code fornito dal docente", style: TextStyle(color: Colors.white)),
              ),
            ),
          )
        ],
      ),
    );
  }
}