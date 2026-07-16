import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationSettingsPage extends StatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  State<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends State<NotificationSettingsPage> {
  // Lista Argomenti (Deve coincidere con quella del Docente)
  final Map<String, bool> _topics = {
    'Generale': true,
    'Cambi Orario': true,
    'Equini': false,
    'Bovini': false,
    'Piccoli Animali': false,
    'Chirurgia': false,
    'Medicina Interna': false,
    'Eventi & Corsi': false,
  };

  bool _isLoading = true;
  String _userRole = 'Studente'; // Default
  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (doc.exists) {
        _userRole = doc.data()?['role'] ?? 'Studente';

        // Se esistono preferenze salvate, caricale
        if (doc.data()!.containsKey('notificationPreferences')) {
          final prefs = Map<String, dynamic>.from(doc.data()!['notificationPreferences']);
          setState(() {
            prefs.forEach((key, value) {
              if (_topics.containsKey(key)) {
                _topics[key] = value == true;
              }
            });
            _isLoading = false;
          });
        } else {
          // Se non ci sono preferenze, imposta i default in base al ruolo
          if (_userRole == 'Studente' || _userRole == 'Erasmus') {
            _topics['Generale'] = true;
            _topics['Cambi Orario'] = true;
          }
          setState(() => _isLoading = false);
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Errore caricamento preferenze: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _savePreferences() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'notificationPreferences': _topics
      }, SetOptions(merge: true));

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Preferenze salvate!'), duration: Duration(seconds: 1)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Errore salvataggio: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isStudent = _userRole == 'Studente' || _userRole == 'Erasmus';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Preferenze Notifiche"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Row(
                children: [
                  Icon(Icons.notifications_active, size: 28, color: Color(0xFF008240)),
                  SizedBox(width: 12),
                  Text(
                    "Gestione Notifiche",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isStudent
                    ? "Come studente, riceverai sempre gli avvisi istituzionali. Puoi scegliere di seguire argomenti extra per ricevere aggiornamenti mirati."
                    : "Seleziona le aree di interesse professionale per ricevere aggiornamenti mirati.",
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const Divider(height: 32),

              Card(
                elevation: 1,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                child: Column(
                  children: _topics.keys.map((key) {
                    // LOGICA DI BLOCCO:
                    // Se sei studente, 'Generale' e 'Cambi Orario' sono obbligatori (bloccati su true)
                    bool isLocked = isStudent && (key == 'Generale' || key == 'Cambi Orario');

                    return Column(
                      children: [
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          title: Text(key, style: TextStyle(fontWeight: FontWeight.bold, color: isLocked ? Colors.grey : Colors.black87)),
                          subtitle: isLocked ? const Text("Obbligatorio per il tuo corso", style: TextStyle(fontSize: 12, color: Colors.grey)) : null,
                          value: isLocked ? true : _topics[key]!,
                          activeColor: primaryGreen,
                          onChanged: isLocked ? null : (val) {
                            setState(() => _topics[key] = val);
                            _savePreferences();
                          },
                        ),
                        if (key != _topics.keys.last)
                          const Divider(height: 1, indent: 20, endIndent: 20),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}