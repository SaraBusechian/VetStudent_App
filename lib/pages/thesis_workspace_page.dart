import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';

class ThesisWorkspacePage extends StatefulWidget {
  final String thesisId;
  final String thesisTitle;

  const ThesisWorkspacePage({super.key, required this.thesisId, required this.thesisTitle});

  @override
  State<ThesisWorkspacePage> createState() => _ThesisWorkspacePageState();
}

class _ThesisWorkspacePageState extends State<ThesisWorkspacePage> {
  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _userRole = 'Studente';
  String _userName = '';
  bool _isUploadingFile = false;

  @override
  void initState() {
    super.initState();
    _fetchUserInfo();
  }

  @override
  void dispose() {
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Recupera il ruolo per colorare correttamente le chat e identificare l'autore
  Future<void> _fetchUserInfo() async {
    if (currentUser == null) return;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      if (doc.exists) {
        setState(() {
          _userRole = doc.data()?['role'] ?? 'Studente';
          _userName = doc.data()?['cognome'] ?? currentUser!.email?.split('@')[0] ?? 'Utente';
        });
      }
    } catch (e) {
      debugPrint("Errore nel recupero utente: $e");
    }
  }

  // ===========================================================================
  // LOGICA CHAT
  // ===========================================================================
  Future<void> _sendMessage() async {
    if (_chatController.text.trim().isEmpty || currentUser == null) return;

    final String text = _chatController.text.trim();
    _chatController.clear();

    try {
      await FirebaseFirestore.instance
          .collection('thesis_workspaces')
          .doc(widget.thesisId)
          .collection('messages')
          .add({
        'text': text,
        'authorId': currentUser!.uid,
        'authorName': _userName,
        'authorRole': _userRole,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // Auto-scroll verso il basso dopo aver inviato
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore invio: $e'), backgroundColor: Colors.red));
    }
  }

  // ===========================================================================
  // LOGICA FILE (CARICAMENTO E DOWNLOAD)
  // ===========================================================================
  Future<void> _uploadFile() async {
    if (currentUser == null) return;

    try {
      // 1. Selezione del file (Rimossa la dicitura ".platform" per compatibilità)
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx'],
      );

      if (result == null) return; // L'utente ha annullato

      setState(() => _isUploadingFile = true);

      final String fileName = result.files.first.name;
      final Reference storageRef = FirebaseStorage.instance
          .ref()
          .child('thesis_files/${widget.thesisId}/${DateTime.now().millisecondsSinceEpoch}_$fileName');

      // 2. Caricamento su Firebase Storage (Supporta Web e Mobile)
      if (kIsWeb) {
        await storageRef.putData(result.files.first.bytes!);
      } else {
        await storageRef.putFile(File(result.files.first.path!));
      }

      // 3. Otteniamo il link pubblico
      final String downloadUrl = await storageRef.getDownloadURL();

      // 4. Salviamo i metadati su Firestore
      await FirebaseFirestore.instance
          .collection('thesis_workspaces')
          .doc(widget.thesisId)
          .collection('files')
          .add({
        'fileName': fileName,
        'fileUrl': downloadUrl,
        'authorId': currentUser!.uid,
        'authorName': _userName,
        'authorRole': _userRole,
        'timestamp': FieldValue.serverTimestamp(),
      });

      // 5. Invia un messaggio automatico in chat per notificare l'upload
      await FirebaseFirestore.instance
          .collection('thesis_workspaces')
          .doc(widget.thesisId)
          .collection('messages')
          .add({
        'text': '📎 Ha caricato un nuovo file: $fileName',
        'authorId': currentUser!.uid,
        'authorName': _userName,
        'authorRole': _userRole,
        'isSystemMessage': true,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('File caricato con successo!'), backgroundColor: Colors.green));

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore caricamento: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isUploadingFile = false);
    }
  }

  Future<void> _openFileUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossibile aprire il file.')));
    }
  }

  // ===========================================================================
  // UI BUILDERS
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        bool isDesktop = constraints.maxWidth > 900;
        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            title: Text(widget.thesisTitle),
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
          ),
          body: isDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
        );
      },
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        Expanded(flex: 3, child: _buildFileList()),
        VerticalDivider(width: 1, color: Colors.grey.shade300),
        Expanded(flex: 2, child: _buildChat()),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            labelColor: primaryGreen,
            indicatorColor: primaryGreen,
            tabs: const [Tab(text: "File Tesi"), Tab(text: "Chat Revisione")],
          ),
          Expanded(child: TabBarView(children: [_buildFileList(), _buildChat()])),
        ],
      ),
    );
  }

  // --- VISTA LISTA FILE ---
  Widget _buildFileList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Documenti e Bozze", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ElevatedButton.icon(
                onPressed: _isUploadingFile ? null : _uploadFile,
                icon: _isUploadingFile
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.upload_file, color: Colors.white, size: 18),
                label: Text(_isUploadingFile ? "CARICAMENTO..." : "CARICA FILE", style: const TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
              )
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('thesis_workspaces')
                .doc(widget.thesisId)
                .collection('files')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      const Text("Nessun file caricato in questo workspace.", style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                  return _buildFileItem(data);
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFileItem(Map<String, dynamic> data) {
    String fileName = data['fileName'] ?? 'Senza Nome';
    String author = data['authorName'] ?? 'Sconosciuto';
    bool isPdf = fileName.toLowerCase().endsWith('.pdf');
    String date = data['timestamp'] != null
        ? DateFormat('dd MMM yyyy, HH:mm').format((data['timestamp'] as Timestamp).toDate())
        : 'Ora';

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isPdf ? Colors.red.shade50 : Colors.blue.shade50,
          child: Icon(isPdf ? FontAwesomeIcons.filePdf : FontAwesomeIcons.fileWord, color: isPdf ? Colors.red : Colors.blue, size: 20),
        ),
        title: Text(fileName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text("Caricato da: $author\n$date", style: const TextStyle(fontSize: 12)),
        isThreeLine: true,
        trailing: IconButton(
          icon: Icon(Icons.download, color: primaryGreen),
          tooltip: "Scarica/Apri File",
          onPressed: () => _openFileUrl(data['fileUrl']),
        ),
      ),
    );
  }

  // --- VISTA CHAT ---
  Widget _buildChat() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: Colors.grey.shade300))),
          child: const Text("Chat Revisione", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('thesis_workspaces')
                .doc(widget.thesisId)
                .collection('messages')
                .orderBy('timestamp', descending: true) // Invertito per far apparire i nuovi in basso (grazie a reverse: true su ListView)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("Invia il primo messaggio.", style: TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                controller: _scrollController,
                reverse: true, // I messaggi più recenti appaiono in basso
                padding: const EdgeInsets.all(16),
                itemCount: snapshot.data!.docs.length,
                itemBuilder: (context, index) {
                  var data = snapshot.data!.docs[index].data() as Map<String, dynamic>;
                  return _buildChatMessage(data);
                },
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: InputDecoration(
                        hintText: "Scrivi un messaggio o un commento...",
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        filled: true,
                        fillColor: Colors.white
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  )
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: primaryGreen,
                child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 18), onPressed: _sendMessage),
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _buildChatMessage(Map<String, dynamic> data) {
    String text = data['text'] ?? '';
    String author = data['authorName'] ?? 'Sconosciuto';
    String role = data['authorRole'] ?? 'Studente';
    bool isSystemMessage = data['isSystemMessage'] ?? false;

    // Controlliamo se il messaggio è mio o dell'altro
    bool isMe = data['authorId'] == currentUser?.uid;
    bool isTeacher = role == 'Docente' || role == 'Admin';

    String time = data['timestamp'] != null
        ? DateFormat('HH:mm - dd/MM').format((data['timestamp'] as Timestamp).toDate())
        : '';

    // Stile speciale per i messaggi di sistema (es. "Ha caricato un nuovo file")
    if (isSystemMessage) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: Colors.amber.shade100, borderRadius: BorderRadius.circular(20)),
            child: Text("$author $text", style: TextStyle(fontSize: 12, color: Colors.amber.shade900, fontWeight: FontWeight.bold)),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          if (!isMe) CircleAvatar(radius: 16, backgroundColor: isTeacher ? primaryGreen : Colors.blueGrey, child: Icon(isTeacher ? FontAwesomeIcons.userTie : Icons.person, size: 14, color: Colors.white)),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? primaryGreen.withOpacity(0.1) : Colors.white,
                border: Border.all(color: isMe ? primaryGreen.withOpacity(0.3) : Colors.grey.shade300),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(isMe ? "Tu" : author, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isTeacher ? primaryGreen : Colors.black87)),
                      const SizedBox(width: 12),
                      Text(time, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(text, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          if (isMe) CircleAvatar(radius: 16, backgroundColor: isTeacher ? primaryGreen : Colors.blueGrey, child: Icon(isTeacher ? FontAwesomeIcons.userTie : Icons.person, size: 14, color: Colors.white)),
        ],
      ),
    );
  }
}