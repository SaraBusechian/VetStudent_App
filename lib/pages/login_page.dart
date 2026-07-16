import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/services.dart'; // Per l'input dei numeri
import 'package:shared_preferences/shared_preferences.dart'; // Per "Ricordami"

// IMPORTIAMO LA DASHBOARD CON PERCORSO RELATIVO
import '../dashboards.dart';

class WebLoginPage extends StatefulWidget {
  const WebLoginPage({super.key});

  @override
  State<WebLoginPage> createState() => _WebLoginPageState();
}

class _WebLoginPageState extends State<WebLoginPage> {
  bool _isLoginView = true; // True = Accedi, False = Registrati
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // --- STATO NUOVE FUNZIONALITÀ ---
  bool _isObscure = true; // Per mostrare/nascondere la password
  bool _rememberMe = false; // Per salvare lo stato "Ricordami"

  // Controller per i campi
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nomeController = TextEditingController();
  final _cognomeController = TextEditingController();
  final _annoController = TextEditingController();
  final _strutturaController = TextEditingController();

  // Ruoli abilitati
  final List<String> _roles = ['Studente', 'Docente', 'Laureato', 'Erasmus', 'Alumnus Erasmus', 'Tutor Aziendale'];
  String _selectedRole = 'Studente';

  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  @override
  void initState() {
    super.initState();
    _loadSavedEmail(); // Carica l'email salvata all'avvio
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nomeController.dispose();
    _cognomeController.dispose();
    _annoController.dispose();
    _strutturaController.dispose();
    super.dispose();
  }

  // --- GESTIONE PREFERENZE: RICORDAMI ---
  Future<void> _loadSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    String? savedEmail = prefs.getString('saved_email');
    bool? remember = prefs.getBool('remember_me');

    if (savedEmail != null && remember == true) {
      setState(() {
        _emailController.text = savedEmail;
        _rememberMe = true;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _tryLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() { _isLoading = true; });

    // Salvataggio o rimozione delle preferenze prima dell'invio
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString('saved_email', _emailController.text.trim());
      await prefs.setBool('remember_me', true);
    } else {
      await prefs.remove('saved_email');
      await prefs.setBool('remember_me', false);
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      // Sblocca l'interfaccia se c'era una pagina sovrapposta da un vecchio logout
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Errore sconosciuto. Riprova.';
      if (e.code == 'user-not-found' || e.code == 'invalid-credential' || e.code == 'wrong-password') {
        errorMessage = 'Email o password non corretti.';
      } else if (e.code == 'invalid-email') {
        errorMessage = 'Formato email non valido.';
      }
      _showErrorSnackBar(errorMessage);
    } catch (e) {
      _showErrorSnackBar('Errore: ${e.toString()}');
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  Future<void> _tryRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() { _isLoading = true; });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text.trim();

      // 1. Registrazione dell'utente su Firebase Auth
      UserCredential userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Creazione della scheda anagrafica del profilo utente su Cloud Firestore
      if (userCredential.user != null) {
        Map<String, dynamic> userData = {
          'email': email,
          'role': _selectedRole,
          'nome': _nomeController.text.trim(),
          'cognome': _cognomeController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        };

        if (_selectedRole == 'Studente' || _selectedRole == 'Erasmus') {
          userData['annoDiCorso'] = int.tryParse(_annoController.text) ?? 1;
        }

        if (_selectedRole == 'Tutor Aziendale') {
          userData['struttura'] = _strutturaController.text.trim();
        }

        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set(userData);
      }

      // Sblocca l'interfaccia se c'era una pagina sovrapposta
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }

    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Errore registrazione.';
      if (e.code == 'weak-password') errorMessage = 'Password troppo debole (minimo 6 caratteri).';
      else if (e.code == 'email-already-in-use') errorMessage = 'Questa email risulta già registrata.';

      _showErrorSnackBar(errorMessage);
    } catch (e) {
      _showErrorSnackBar('Errore: ${e.toString()}');
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showErrorSnackBar('Inserisci la tua email nel campo sopra per il reset della password.');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Email di ripristino inviata a $email'), backgroundColor: Colors.green));
    } catch (e) {
      _showErrorSnackBar('Errore: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool showAnnoDiCorso = !_isLoginView && (_selectedRole == 'Studente' || _selectedRole == 'Erasmus');
    final bool showStruttura = !_isLoginView && (_selectedRole == 'Tutor Aziendale');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(_isLoginView ? 'Accesso Area Riservata' : 'Registrazione Profilo'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FaIcon(
                    _isLoginView ? FontAwesomeIcons.userLock : FontAwesomeIcons.userPlus,
                    size: 80,
                    color: primaryGreen,
                  ),
                  const SizedBox(height: 24),

                  Text(
                    _isLoginView ? 'Bentornato nel Portale!' : 'Crea un Account',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // CAMPI ANAGRAFICI REGISTRAZIONE
                  if (!_isLoginView) ...[
                    Row(children: [
                      Expanded(child: TextFormField(controller: _nomeController, decoration: const InputDecoration(labelText: 'Nome *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white), validator: (v) => v!.isEmpty ? 'Richiesto' : null)),
                      const SizedBox(width: 16),
                      Expanded(child: TextFormField(controller: _cognomeController, decoration: const InputDecoration(labelText: 'Cognome *', border: OutlineInputBorder(), filled: true, fillColor: Colors.white), validator: (v) => v!.isEmpty ? 'Richiesto' : null)),
                    ]),
                    const SizedBox(height: 16),
                  ],

                  // CAMPO EMAIL
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email Istituzionale *', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Inserisci un indirizzo email valido' : null,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),

                  // CAMPO PASSWORD CON OCCHIOLINO
                  TextFormField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Password *',
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.white,
                      suffixIcon: IconButton(
                        icon: Icon(_isObscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _isObscure = !_isObscure),
                      ),
                    ),
                    validator: (v) => (v == null || v.length < 6) ? 'Minimo 6 caratteri' : null,
                    obscureText: _isObscure,
                    onFieldSubmitted: (_) { if (_isLoginView) _tryLogin(); },
                  ),

                  // OPZIONI LOGIN: RICORDAMI & RESET
                  if (_isLoginView) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        SizedBox(
                          height: 24,
                          width: 24,
                          child: Checkbox(
                            value: _rememberMe,
                            activeColor: primaryGreen,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            onChanged: (val) => setState(() => _rememberMe = val!),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text("Ricordami", style: TextStyle(fontSize: 14)),
                        const Spacer(),
                        TextButton(
                            onPressed: _isLoading ? null : _resetPassword,
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 0), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                            child: Text('Password dimenticata?', style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold, fontSize: 13))
                        ),
                      ],
                    ),
                  ],

                  // OPZIONI REGISTRAZIONE: RUOLO & ANNO DI CORSO
                  if (!_isLoginView) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedRole,
                      decoration: const InputDecoration(labelText: 'Ruolo / Profilo *', prefixIcon: Icon(Icons.school_outlined), border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                      items: _roles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                      onChanged: (v) => setState(() => _selectedRole = v!),
                    ),

                    if (showAnnoDiCorso) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _annoController,
                        decoration: const InputDecoration(labelText: 'Anno di Corso (1-6) *', prefixIcon: Icon(Icons.calendar_today), border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Inserisci l\'anno';
                          final n = int.tryParse(value);
                          if (n == null || n < 1 || n > 6) return 'Valido tra 1 e 6';
                          return null;
                        },
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      ),
                    ],

                    if (showStruttura) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _strutturaController,
                        decoration: const InputDecoration(
                            labelText: 'Struttura di Riferimento *',
                            hintText: 'Es: Equivet, Az. Agricola Rossi...',
                            prefixIcon: Icon(Icons.business),
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Colors.white
                        ),
                        validator: (value) => (value == null || value.isEmpty) ? 'Inserisci la struttura' : null,
                      ),
                    ],
                  ],

                  const SizedBox(height: 28),

                  _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : ElevatedButton.icon(
                    icon: Icon(_isLoginView ? Icons.login : Icons.person_add_alt_1),
                    label: Text(_isLoginView ? 'ACCEDI' : 'REGISTRATI'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: _isLoginView ? _tryLogin : _tryRegister,
                  ),

                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_isLoginView ? 'Non hai ancora un account?' : 'Sei già registrato?'),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isLoginView = !_isLoginView;
                            _formKey.currentState?.reset();
                          });
                        },
                        child: Text(_isLoginView ? 'Registrati' : 'Accedi', style: TextStyle(color: primaryGreen, fontWeight: FontWeight.bold)),
                      ),
                    ],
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