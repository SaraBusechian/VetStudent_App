import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// --- IMPORT DEI NOSTRI FILE PRINCIPALI ---
// Nota: Assicurati che i percorsi corrispondano a dove salverai i file.
// Per comodità, daremo per scontato che metterai le dashboard nella root di 'lib'
// e le pagine in 'lib/pages/'
import 'pages/login_page.dart';
import 'dashboards.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // INIZIALIZZAZIONE FIREBASE INTELLIGENTE (kIsWeb)
  // Usa automaticamente le chiavi corrette in base al dispositivo!
  await Firebase.initializeApp(
    options: kIsWeb
        ? const FirebaseOptions(
      // CHIAVI WEB (dal tuo vecchio admin_portal)
      apiKey: "AIzaSyA2yuxZGZpWyZ1pY2ApadeMijAFwTgQRpI",
      authDomain: "app-didattica-vet.firebaseapp.com",
      projectId: "app-didattica-vet",
      storageBucket: "app-didattica-vet.firebasestorage.app",
      messagingSenderId: "778220881789",
      appId: "1:778220881789:web:6a408332ec93a5b9556e14",
    )
        : const FirebaseOptions(
      // CHIAVI ANDROID (dalla tua vecchia app_risorse)
      apiKey: "AIzaSyDQ48Z7a5Xhpx-QhoFPQM8U0UVFjuOOj3I",
      appId: "1:778220881789:android:c4a86ff5fe60b0ef556e14",
      messagingSenderId: "778220881789",
      projectId: "app-didattica-vet",
      storageBucket: "app-didattica-vet.firebasestorage.app",
    ),
  );

  runApp(const VetStudentApp());
}

class VetStudentApp extends StatelessWidget {
  const VetStudentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VetStudent Unificato',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'Inter', // Assicurati di copiare la cartella 'fonts' nel nuovo progetto!
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF008240),
          primary: const Color(0xFF008240),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF008240),
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      // Il punto di partenza dell'app è il nostro "Cancello"
      home: const AuthGate(),
    );
  }
}

// ==============================================================================
// 1. AUTH GATE: Controlla se sei loggato o no
// ==============================================================================
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF008240))));
        }

        // Se sei loggato, passi al controllo del ruolo
        if (snapshot.hasData) {
          return const RoleGateScreen();
        }

        // Se NON sei loggato, vedi la pagina di Login unificata
        return const WebLoginPage();
      },
    );
  }
}

// ==============================================================================
// 2. ROLE GATE: Il "Vigile Urbano" che ti smista in base al ruolo
// ==============================================================================
class RoleGateScreen extends StatelessWidget {
  const RoleGateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const WebLoginPage(); // Fallback di sicurezza

    return FutureBuilder<DocumentSnapshot>(
      // Leggiamo la scheda anagrafica dell'utente dal database
      future: FirebaseFirestore.instance.collection('users').doc(user.uid).get(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF008240))));
        }

        if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
          // Se per qualche motivo manca il ruolo, fallback a Studente
          return const StudentDashboard(userRole: 'Studente', annoDiCorso: 1);
        }

        final userData = snapshot.data!.data() as Map<String, dynamic>;
        final String role = userData['role'] ?? 'Studente';

        // RECUPERA L'ANNO DI CORSO DAL DATABASE (Default 1 se non c'è)
        int annoDiCorso = 1;
        if (userData.containsKey('annoDiCorso')) {
          var annoRaw = userData['annoDiCorso'];
          if (annoRaw is int) annoDiCorso = annoRaw;
          else if (annoRaw is String) annoDiCorso = int.tryParse(annoRaw) ?? 1;
        }

        // SMISTAMENTO UFFICIALE
        if (role == 'Docente' || role == 'Tutor Aziendale' || role == 'Admin') {
          return AdminDashboard(userRole: role);
        } else {
          // Per 'Studente', 'Erasmus', 'Laureato' ecc. PASSIAMO L'ANNO
          return StudentDashboard(userRole: role, annoDiCorso: annoDiCorso);
        }
      },
    );
  }
}