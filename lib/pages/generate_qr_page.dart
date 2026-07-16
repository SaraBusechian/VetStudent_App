import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';

class GenerateQrPage extends StatefulWidget {
  const GenerateQrPage({super.key});

  @override
  State<GenerateQrPage> createState() => _GenerateQrPageState();
}

class _GenerateQrPageState extends State<GenerateQrPage> {
  final _lessonNameController = TextEditingController();
  final _descController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  String? _activeQrData;     // L'ID del documento (con eventuale prefisso) da mostrare nel QR
  String? _activeLessonName; // Il nome da mostrare sopra il QR
  String _selectedQrType = 'Registro Presenze'; // Tipo di azione del QR

  // IL VERDE UFFICIALE DI TOR VERGATA
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _lessonNameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _generateNewCode() async {
    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() { _isLoading = true; });

    try {
      // 1. Crea la sessione nello storico (Lezioni/Appelli)
      final docRef = await FirebaseFirestore.instance.collection('lezioni').add({
        'lessonName': _lessonNameController.text.trim(),
        'description': _descController.text.trim(),
        'teacherId': user.uid,
        'teacherEmail': user.email,
        'createdAt': FieldValue.serverTimestamp(),
        'isActive': true,
        'type': _selectedQrType, // Salviamo il tipo per lo storico
      });

      String finalQrData = docRef.id;

      // 2. Se è un Quiz, prepariamo l'ambiente Quiz nel DB e aggiungiamo il prefisso
      if (_selectedQrType == 'Lancio Quiz') {
        await FirebaseFirestore.instance.collection('quizzes').doc(docRef.id).set({
          'title': _lessonNameController.text.trim(),
          'isActive': true,
          'questions': [
            {
              'question': 'Il docente ha avviato un quiz rapido. Sei pronto?',
              'options': ['Sì, prontissimo!', 'Abbastanza', 'Non molto', 'Aiuto!'],
              'correctIndex': 0,
            }
          ]
        });
        finalQrData = 'QUIZ_${docRef.id}'; // Il prefisso che "sveglia" l'app degli studenti
      }

      setState(() {
        _activeQrData = finalQrData;
        _activeLessonName = _lessonNameController.text.trim();
        _isLoading = false;
        _lessonNameController.clear();
        _descController.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$_selectedQrType generato! Mostra il QR agli studenti.'), backgroundColor: primaryGreen)
        );
      }

    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
      setState(() => _isLoading = false);
    }
  }

  void _showExistingQr(String docId, String lessonName, String type) {
    setState(() {
      _activeQrData = type == 'Lancio Quiz' ? 'QUIZ_$docId' : docId;
      _activeLessonName = lessonName;
    });
  }

  void _resetToForm() {
    setState(() {
      _activeQrData = null;
      _activeLessonName = null;
    });
  }

  Future<void> _toggleLessonStatus(String docId, bool currentStatus, String type) async {
    try {
      await FirebaseFirestore.instance.collection('lezioni').doc(docId).update({
        'isActive': !currentStatus,
      });

      // Se chiudiamo un quiz dalla lista, assicuriamoci di chiuderlo anche nella sua collezione
      if (type == 'Lancio Quiz') {
        await FirebaseFirestore.instance.collection('quizzes').doc(docId).update({
          'isActive': !currentStatus,
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(!currentStatus ? 'QR riattivato.' : 'QR disattivato correttamente.'),
                backgroundColor: !currentStatus ? primaryGreen : Colors.orange
            )
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Media Query per determinare se siamo su PC (schermo largo) o Mobile (schermo stretto)
    final bool isDesktop = MediaQuery.of(context).size.width > 800;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generatore QR Universale'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.white,
      body: isDesktop
          ? _buildDesktopLayout() // Il layout a due colonne per la WebApp
          : _buildMobileLayout(), // Il layout a scorrimento per l'App
    );
  }

  // ===========================================================================
  // LAYOUT DESKTOP / WEB (Master-Detail View)
  // ===========================================================================
  Widget _buildDesktopLayout() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gestione Appelli e Quiz',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGreen),
          ),
          const SizedBox(height: 8),
          Text(
            'Genera codici per le presenze in aula o per lanciare Quiz interattivi sulla LIM.',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 32),

          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // COLONNA SINISTRA: STORICO
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(border: Border(right: BorderSide(color: Colors.grey.shade300))),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.history, color: Colors.blueGrey),
                            SizedBox(width: 8),
                            Text("Archivio QR Generati", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Expanded(child: _buildHistoryList()),
                      ],
                    ),
                  ),
                ),

                // COLONNA DESTRA: GENERATORE / VISUALIZZATORE
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: _activeQrData == null ? _buildForm() : _buildQrDisplay(isDesktop: true),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // LAYOUT MOBILE (Scorrimento verticale)
  // ===========================================================================
  Widget _buildMobileLayout() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: primaryGreen,
            indicatorColor: primaryGreen,
            tabs: const [
              Tab(icon: Icon(Icons.qr_code_scanner), text: "Genera QR"),
              Tab(icon: Icon(Icons.history), text: "Archivio"),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: _activeQrData == null ? _buildForm() : _buildQrDisplay(isDesktop: false),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildHistoryList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // COMPONENTI COMUNI (Usati sia da Mobile che da Desktop)
  // ===========================================================================

  Widget _buildHistoryList() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Errore Autenticazione"));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('lezioni')
          .where('teacherId', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text("Nessun codice generato.", style: TextStyle(color: Colors.grey)));
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final bool isActive = data['isActive'] ?? false;
            final String type = data['type'] ?? 'Registro Presenze';

            String dataStr = '-';
            if (data['createdAt'] != null) {
              dataStr = DateFormat('dd/MM/yyyy HH:mm').format((data['createdAt'] as Timestamp).toDate());
            }

            IconData rowIcon = type == 'Lancio Quiz' ? Icons.quiz : Icons.qr_code;
            Color rowColor = type == 'Lancio Quiz' ? Colors.purple : primaryGreen;

            return Card(
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: BorderSide(color: Colors.grey.shade300)),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(rowIcon, color: isActive ? rowColor : Colors.grey),
                title: Text(data['lessonName'] ?? 'Senza Nome', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text("$type • $dataStr", style: const TextStyle(fontSize: 11)),
                trailing: Tooltip(
                  message: 'Attiva/Chiudi Accessi',
                  child: Switch(
                    value: isActive,
                    activeColor: rowColor,
                    onChanged: (val) => _toggleLessonStatus(doc.id, isActive, type),
                  ),
                ),
                onTap: () => _showExistingQr(doc.id, data['lessonName'] ?? 'Sessione', type),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildForm() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(FontAwesomeIcons.expand, size: 64, color: Colors.blueGrey),
        const SizedBox(height: 24),
        const Text("Genera Nuovo QR Code", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text("Scegli l'azione che vuoi attivare sugli smartphone degli studenti.", style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
        const SizedBox(height: 40),

        Form(
          key: _formKey,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedQrType,
                  decoration: InputDecoration(
                    labelText: 'Cosa deve attivare questo QR? *',
                    prefixIcon: const Icon(Icons.touch_app),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.green.shade50,
                  ),
                  items: ['Registro Presenze', 'Lancio Quiz'].map((type) {
                    return DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(fontWeight: FontWeight.bold)));
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedQrType = val!),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _lessonNameController,
                  decoration: InputDecoration(
                      labelText: 'Titolo Lezione / Quiz *',
                      hintText: 'Es. Clinica Medica - Fisiologia',
                      prefixIcon: const Icon(Icons.class_),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[50]
                  ),
                  validator: (v) => (v == null || v.isEmpty) ? 'Richiesto' : null,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _descController,
                  decoration: InputDecoration(
                      labelText: 'Descrizione (Opzionale)',
                      hintText: 'Es. Argomenti trattati...',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[50]
                  ),
                ),
                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _generateNewCode,
                    icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.qr_code_2, color: Colors.white),
                    label: Text(_isLoading ? 'GENERAZIONE IN CORSO...' : 'GENERA CODICE QR', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedQrType == 'Lancio Quiz' ? Colors.purple : primaryGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQrDisplay({required bool isDesktop}) {
    bool isQuiz = _activeQrData!.startsWith('QUIZ_');

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
              color: isQuiz ? Colors.purple.shade50 : Colors.green.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: isQuiz ? Colors.purple.shade200 : Colors.green.shade200)
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(isQuiz ? Icons.gamepad : Icons.sensors, size: 16, color: isQuiz ? Colors.purple : primaryGreen),
              const SizedBox(width: 8),
              Text(
                  isQuiz ? "Quiz Attivo! In attesa di risposte..." : "In attesa di scansioni dalle App degli Studenti...",
                  style: TextStyle(color: isQuiz ? Colors.purple.shade700 : primaryGreen, fontWeight: FontWeight.bold)
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _activeLessonName ?? "Sessione Attiva",
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),

        // QR CODE INGRANDITO PER LA LIM O CELLULARE
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey.shade300, width: 2),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: isQuiz ? Colors.purple.withOpacity(0.1) : primaryGreen.withOpacity(0.1), blurRadius: 15, spreadRadius: 2)]
          ),
          child: QrImageView(
            data: _activeQrData!, // Contiene l'ID o "QUIZ_ID"
            version: QrVersions.auto,
            size: isDesktop ? 300.0 : 200.0, // Su PC è più grande per la LIM
            foregroundColor: Colors.black,
          ),
        ),

        const SizedBox(height: 40),
        SizedBox(
          width: isDesktop ? 300 : double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            onPressed: _resetToForm,
            icon: const Icon(Icons.add),
            label: const Text('CREA UN ALTRO CODICE'),
            style: OutlinedButton.styleFrom(
              foregroundColor: primaryGreen,
              side: BorderSide(color: primaryGreen, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }
}