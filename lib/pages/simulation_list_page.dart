import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SimulationListPage extends StatefulWidget {
  const SimulationListPage({super.key});

  @override
  State<SimulationListPage> createState() => _SimulationListPageState();
}

class _SimulationListPageState extends State<SimulationListPage> {
  // URL del catalogo su GitHub
  final String _catalogUrl = 'https://sarabusechian.github.io/Risorse_medicina_interna_veterinaria/simulations.json';

  late Future<List<dynamic>> _simulationsFuture;
  final Color primaryGreen = const Color(0xFF008240); // Verde Ufficiale Tor Vergata

  @override
  void initState() {
    super.initState();
    _simulationsFuture = _fetchSimulations();
  }

  Future<List<dynamic>> _fetchSimulations() async {
    try {
      final response = await http.get(Uri.parse(_catalogUrl));
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      } else {
        throw Exception('Errore caricamento: ${response.statusCode}');
      }
    } catch (e) {
      // In caso di errore (es. offline), ritorna lista vuota o lancia errore
      // Qui potremmo gestire una cache locale in futuro
      return [];
    }
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossibile aprire il link. Assicurati di essere connesso a internet.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Sfondo uniforme
      appBar: AppBar(
        title: const Text('Simulazioni Cliniche Twine'),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800), // Ottimizzazione Web/Desktop
          child: FutureBuilder<List<dynamic>>(
            future: _simulationsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Center(child: CircularProgressIndicator(color: primaryGreen));
              } else if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      const Text('Errore di connessione al catalogo.'),
                      Text(snapshot.error.toString(), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => setState(() => _simulationsFuture = _fetchSimulations()),
                        style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
                        child: const Text('Riprova'),
                      )
                    ],
                  ),
                );
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('Nessuna simulazione disponibile al momento.'));
              }

              final simulations = snapshot.data!;

              return ListView.builder(
                padding: const EdgeInsets.all(24),
                itemCount: simulations.length,
                itemBuilder: (context, index) {
                  final sim = simulations[index];
                  final worksheetUrl = sim['worksheet_url'];

                  return Card(
                    elevation: 1,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _getTypeColor(sim['type']).withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(FontAwesomeIcons.laptopMedical, color: _getTypeColor(sim['type']), size: 24),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      sim['title'] ?? 'Simulazione',
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    if (sim['type'] != null)
                                      Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _getTypeColor(sim['type']).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          sim['type'],
                                          style: TextStyle(fontSize: 12, color: _getTypeColor(sim['type']), fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            sim['description'] ?? 'Descrizione non disponibile.',
                            style: const TextStyle(color: Colors.black87),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (worksheetUrl != null) ...[
                                OutlinedButton.icon(
                                  onPressed: () => _openLink(worksheetUrl),
                                  icon: const Icon(FontAwesomeIcons.fileWord, size: 16),
                                  label: const Text('Scarica Scheda'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.blue.shade700,
                                    side: BorderSide(color: Colors.blue.shade700),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _openLink(sim['url']),
                                  icon: const Icon(Icons.play_arrow),
                                  label: const Text('AVVIA SIMULAZIONE'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryGreen,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Color _getTypeColor(String? type) {
    if (type == null) return Colors.grey;
    if (type.contains('Equini') || type.contains('Cavallo')) return Colors.brown;
    if (type.contains('Buiatria') || type.contains('Bovino')) return Colors.orange;
    if (type.contains('Piccoli') || type.contains('Cane')) return Colors.blue;
    return primaryGreen;
  }
}