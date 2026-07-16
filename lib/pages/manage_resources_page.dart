import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class ManageResourcesWeb extends StatefulWidget {
  const ManageResourcesWeb({super.key});
  @override
  State<ManageResourcesWeb> createState() => _ManageResourcesWebState();
}

class _ManageResourcesWebState extends State<ManageResourcesWeb> {
  final _titleCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _customTopicCtrl = TextEditingController();

  String _selectedType = 'Articolo';
  final List<String> _types = ['Articolo', 'Libro', 'Video', 'Slides', 'News', 'Altro'];

  bool _sendNotification = true;
  String _selectedTopic = 'Generale';

  final List<String> _topics = [
    'Generale',
    'Anatomia', 'Fisiologia', 'Etologia',
    'Malattie Infettive', 'Parassitologia', 'Anatomia Patologica',
    'Ispezione Alimenti', 'Farmacologia', 'Medicina Interna',
    'Chirurgia', 'Ostetricia', 'Genetica', 'Alimentazione', 'Zootecnia',
    'Cane', 'Gatto', 'Bovino', 'Equino', 'Piccoli Ruminanti', 'Suino', 'Esotici',
    'Convegni & Corsi', 'Avvisi Istituzionali',
    'Altro (Specifica...)'
  ];

  bool _isLoading = false;
  final Color primaryGreen = const Color(0xFF008240);

  @override
  void dispose() {
    _titleCtrl.dispose();
    _linkCtrl.dispose();
    _descCtrl.dispose();
    _customTopicCtrl.dispose();
    super.dispose();
  }

  Future<void> _addResource() async {
    final user = FirebaseAuth.instance.currentUser;

    if (_titleCtrl.text.isEmpty || _linkCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titolo e Link sono obbligatori!'), backgroundColor: Colors.red));
      return;
    }

    String finalTopic = _selectedTopic;
    if (_selectedTopic == 'Altro (Specifica...)') {
      if (_customTopicCtrl.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Specifica l\'argomento per "Altro"!'), backgroundColor: Colors.red));
        return;
      }
      finalTopic = _customTopicCtrl.text.trim();
    }

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance.collection('public_resources').add({
        'titolo': _titleCtrl.text.trim(),
        'tipo': _selectedType,
        'topic': finalTopic,
        'link': _linkCtrl.text.trim(),
        'descrizione': _descCtrl.text.trim(),
        'authorName': user?.email ?? 'Docente',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (_sendNotification) {
        await FirebaseFirestore.instance.collection('notifications').add({
          'title': 'Nuova Risorsa: ${_titleCtrl.text}',
          'body': 'È stato caricato un nuovo $_selectedType in $finalTopic.',
          'topic': finalTopic,
          'targetRole': 'All',
          'timestamp': FieldValue.serverTimestamp(),
          'author': 'Docente',
          'link': _linkCtrl.text.trim(),
        });
      }

      _resetForm();
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Risorsa pubblicata e notifica inviata!'), backgroundColor: Colors.green));
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red));
    } finally {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _titleCtrl.clear();
    _linkCtrl.clear();
    _descCtrl.clear();
    _customTopicCtrl.clear();
    setState(() {
      _selectedType = 'Articolo';
      _selectedTopic = 'Generale';
      _sendNotification = true;
    });
  }

  Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url)) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossibile aprire il link.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Risorse Didattiche', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueGrey[800])),
                const SizedBox(height: 8),
                Text('Carica materiale e notifica studenti e laureati.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              ],
            ),
          ],
        ),
        const SizedBox(height: 32),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('public_resources').orderBy('createdAt', descending: true).snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    if (snapshot.data!.docs.isEmpty) return const Center(child: Text('Nessuna risorsa caricata.'));

                    return ListView.separated(
                      padding: const EdgeInsets.only(right: 16),
                      itemCount: snapshot.data!.docs.length,
                      separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        var doc = snapshot.data!.docs[index];
                        var data = doc.data() as Map<String, dynamic>;

                        IconData icon;
                        Color iconColor;
                        switch (data['tipo']) {
                          case 'Libro': icon = FontAwesomeIcons.book; iconColor = Colors.brown; break;
                          case 'Video': icon = FontAwesomeIcons.youtube; iconColor = Colors.red; break;
                          case 'Slides': icon = FontAwesomeIcons.filePowerpoint; iconColor = Colors.orange; break;
                          default: icon = FontAwesomeIcons.fileLines; iconColor = primaryGreen;
                        }

                        String topic = data['topic'] ?? 'Generale';
                        String dateStr = data['createdAt'] != null ? DateFormat('dd/MM/yyyy').format((data['createdAt'] as Timestamp).toDate()) : '-';

                        return Card(
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(color: iconColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                              child: Icon(icon, color: iconColor, size: 20),
                            ),
                            title: Text(data['titolo'], style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Row(children: [
                                  Chip(label: Text(topic, style: const TextStyle(fontSize: 10, color: Colors.white)), backgroundColor: Colors.blueGrey, padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                                  const SizedBox(width: 8),
                                  Text('${data['tipo']} • $dateStr', style: const TextStyle(fontSize: 12)),
                                ]),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(icon: const Icon(Icons.open_in_new, color: Colors.blue), onPressed: () => _launchURL(data['link'])),
                                IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => doc.reference.delete()),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              Expanded(
                flex: 1,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.cloud_upload, color: primaryGreen),
                              const SizedBox(width: 8),
                              const Text('Nuova Risorsa', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(height: 24),

                          TextField(
                              controller: _titleCtrl,
                              decoration: InputDecoration(labelText: 'Titolo Risorsa *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), filled: true, fillColor: Colors.grey[50])
                          ),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _selectedType,
                                  decoration: InputDecoration(labelText: 'Formato', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                                  items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                                  onChanged: (v) => setState(() => _selectedType = v!),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _selectedTopic,
                                  decoration: InputDecoration(labelText: 'Argomento (Tag)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                                  items: _topics.map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis))).toList(),
                                  onChanged: (v) => setState(() => _selectedTopic = v!),
                                  isExpanded: true,
                                ),
                              ),
                            ],
                          ),

                          if (_selectedTopic == 'Altro (Specifica...)') ...[
                            const SizedBox(height: 16),
                            TextField(
                                controller: _customTopicCtrl,
                                decoration: InputDecoration(
                                    labelText: 'Specifica Argomento *',
                                    hintText: 'Es. Medicina Legale, Management...',
                                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                                    prefixIcon: const Icon(Icons.edit)
                                )
                            ),
                          ],

                          const SizedBox(height: 16),

                          TextField(
                              controller: _linkCtrl,
                              decoration: InputDecoration(labelText: 'Link / URL *', prefixIcon: const Icon(Icons.link), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)))
                          ),
                          const SizedBox(height: 16),

                          TextField(controller: _descCtrl, decoration: InputDecoration(labelText: 'Descrizione', border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))), maxLines: 3),

                          const SizedBox(height: 16),

                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text("Invia Notifica Push", style: TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text("Avvisa gli utenti interessati a '${_selectedTopic == 'Altro (Specifica...)' ? 'questo argomento' : _selectedTopic}'", style: const TextStyle(fontSize: 12)),
                            value: _sendNotification,
                            activeColor: primaryGreen,
                            onChanged: (val) => setState(() => _sendNotification = val),
                          ),

                          const SizedBox(height: 24),
                          SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                  onPressed: _isLoading ? null : _addResource,
                                  icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.publish, color: Colors.white),
                                  label: Text(_isLoading ? 'CARICAMENTO...' : 'PUBBLICA RISORSA', style: const TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)))
                              )
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}