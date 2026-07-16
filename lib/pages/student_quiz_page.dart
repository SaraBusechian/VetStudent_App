import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class StudentQuizPage extends StatefulWidget {
  final String quizId;

  const StudentQuizPage({super.key, required this.quizId});

  @override
  State<StudentQuizPage> createState() => _StudentQuizPageState();
}

class _StudentQuizPageState extends State<StudentQuizPage> {
  final List<Color> _answerColors = [
    Colors.red.shade600,
    Colors.blue.shade600,
    Colors.orange.shade700,
    Colors.green.shade700
  ];

  final List<IconData> _answerIcons = [
    Icons.square,
    Icons.circle,
    Icons.change_history,
    Icons.diamond
  ];

  final Color primaryGreen = const Color(0xFF008240); // Verde Tor Vergata

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text("Quiz interattivo"),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('quizzes').doc(widget.quizId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Il quiz non è attualmente attivo."));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final bool isActive = data['isActive'] ?? false;
          final List<dynamic> questions = data['questions'] ?? [];
          final String quizTitle = data['title'] ?? 'Quiz Sconosciuto';

          if (!isActive) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(FontAwesomeIcons.lock, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text("Il Docente ha chiuso questo Quiz.", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            );
          }

          return _QuizRunner(
              quizId: widget.quizId,
              quizTitle: quizTitle,
              questions: questions,
              colors: _answerColors,
              icons: _answerIcons
          );
        },
      ),
    );
  }
}

class _QuizRunner extends StatefulWidget {
  final String quizId;
  final String quizTitle;
  final List<dynamic> questions;
  final List<Color> colors;
  final List<IconData> icons;

  const _QuizRunner({required this.quizId, required this.quizTitle, required this.questions, required this.colors, required this.icons});

  @override
  State<_QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends State<_QuizRunner> {
  int _currentIdx = 0;
  int _score = 0;
  bool _answered = false;
  int? _selectedOpt;
  bool _isSaving = false;

  final Color primaryGreen = const Color(0xFF008240);

  Future<void> _saveResults() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('quiz_results').add({
        'studentId': user.uid,
        'studentEmail': user.email,
        'quizId': widget.quizId,
        'quizTitle': widget.quizTitle,
        'score': _score,
        'total': widget.questions.length,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Errore salvataggio quiz: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentIdx >= widget.questions.length) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FontAwesomeIcons.trophy, size: 80, color: Colors.amber),
            const SizedBox(height: 24),
            const Text("Quiz Completato!", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text("Punteggio: $_score / ${widget.questions.length}", style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 32),
            OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                    foregroundColor: primaryGreen,
                    side: BorderSide(color: primaryGreen)
                ),
                child: const Text("Torna alla Home")
            )
          ],
        ),
      );
    }

    final q = widget.questions[_currentIdx];
    final List<dynamic> options = q['options'];
    final int correctIdx = q['correctIndex'];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop per il Quiz
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text("Domanda ${_currentIdx + 1} di ${widget.questions.length}", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Text(q['question'], style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
              const SizedBox(height: 40),

              ...List.generate(options.length, (index) {
                bool isCorrect = index == correctIdx;
                bool isSelected = index == _selectedOpt;

                Color bgColor = widget.colors[index % widget.colors.length];
                if (_answered) {
                  if (isCorrect) bgColor = Colors.green;
                  else if (isSelected) bgColor = Colors.red;
                  else bgColor = Colors.grey.shade400;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(20),
                        backgroundColor: bgColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(width: 4, color: _answered && isSelected ? Colors.black : Colors.transparent)
                        )
                    ),
                    onPressed: _answered ? null : () {
                      setState(() {
                        _answered = true;
                        _selectedOpt = index;
                        if (index == correctIdx) _score++;
                      });
                    },
                    child: Row(
                      children: [
                        Icon(widget.icons[index % widget.icons.length], size: 24),
                        const SizedBox(width: 16),
                        Expanded(child: Text(options[index], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                        if (_answered && index == correctIdx) const Icon(Icons.check_circle, color: Colors.white, size: 28),
                        if (_answered && index == _selectedOpt && index != correctIdx) const Icon(Icons.cancel, color: Colors.white, size: 28),
                      ],
                    ),
                  ),
                );
              }),

              const Spacer(),
              if (_answered)
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                    ),
                    onPressed: _isSaving ? null : () async {
                      if (_currentIdx < widget.questions.length - 1) {
                        setState(() {
                          _currentIdx++;
                          _answered = false;
                          _selectedOpt = null;
                        });
                      } else {
                        setState(() => _isSaving = true);
                        await _saveResults(); // Salva nel DB al termine
                        setState(() {
                          _isSaving = false;
                          _currentIdx++; // Scatena la schermata finale
                        });
                      }
                    },
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : Text(_currentIdx < widget.questions.length - 1 ? "PROSSIMA DOMANDA" : "VEDI RISULTATI E SALVA", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }
}