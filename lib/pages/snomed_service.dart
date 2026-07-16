import 'dart:convert';
import 'package:http/http.dart' as http;

class SnomedTerm {
  final String code;
  final String term;

  SnomedTerm({required this.code, required this.term});

  factory SnomedTerm.fromJson(Map<String, dynamic> json) {
    return SnomedTerm(
      code: json['code'] ?? '',
      term: json['term'] ?? '',
    );
  }

  @override
  String toString() => term; // Importante per l'Autocomplete
}

class SnomedService {
  // URL ATTIVO: Punta al file che caricherai su GitHub
  static const String _url = 'https://sarabusechian.github.io/Risorse_medicina_interna_veterinaria/snomed.json';

  // Cache in memoria
  static List<SnomedTerm> _cachedTerms = [];

  // Fallback locale (Esteso) se non c'è internet o il file non esiste ancora
  static final List<SnomedTerm> _localFallback = [
    SnomedTerm(code: '2334000', term: 'Otite Esterna'),
    SnomedTerm(code: '34000006', term: 'Gastroenterite'),
    SnomedTerm(code: '73783005', term: 'Frattura ossea'),
    SnomedTerm(code: '363346000', term: 'Polmonite'),
    SnomedTerm(code: '444407001', term: 'Dislocazione dell\'abomaso'),
    SnomedTerm(code: '239873007', term: 'Laminite'),
    SnomedTerm(code: '38830002', term: 'Colica'),
    SnomedTerm(code: '416930006', term: 'Mastite'),
    SnomedTerm(code: '27550009', term: 'Diabete Mellito'),
    SnomedTerm(code: '8098009', term: 'Insufficienza Renale Cronica'),
    SnomedTerm(code: '34014006', term: 'Parvovirosi'),
    SnomedTerm(code: '6142004', term: 'Influenza Equina'),
    // Aggiungi qui altri termini comuni per il fallback offline
  ];

  static Future<List<SnomedTerm>> getTerms(String query) async {
    // 1. Carica se la cache è vuota
    if (_cachedTerms.isEmpty) {
      try {
        final response = await http.get(Uri.parse(_url));
        if (response.statusCode == 200) {
          final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
          _cachedTerms = data.map((json) => SnomedTerm.fromJson(json)).toList();
        } else {
          // Se il file non c'è ancora (404), usa il fallback silenziosamente
          _cachedTerms = _localFallback;
        }
      } catch (e) {
        // Se errore di rete, usa fallback
        _cachedTerms = _localFallback;
      }
    }

    // 2. Filtra in memoria (veloce per < 5000 termini)
    if (query.isEmpty) return _cachedTerms;

    return _cachedTerms.where((item) {
      return item.term.toLowerCase().contains(query.toLowerCase()) ||
          item.code.contains(query);
    }).toList();
  }

  // Helper per trovare il nome dal codice (per il prefill quando apri un caso esistente)
  static String getTermName(String code) {
    try {
      return _cachedTerms.firstWhere((term) => term.code == code).term;
    } catch (e) {
      // Se non lo trova nella cache, cerchiamo nel fallback
      try {
        return _localFallback.firstWhere((term) => term.code == code).term;
      } catch (e2) {
        return 'Diagnosi ($code)'; // Ritorna almeno il codice se proprio non trova nulla
      }
    }
  }
}