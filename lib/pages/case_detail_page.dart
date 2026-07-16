import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class CaseDetailWeb extends StatelessWidget {
  final Map<String, dynamic> caseData;
  final DocumentReference caseRef;

  const CaseDetailWeb({super.key, required this.caseData, required this.caseRef});

  @override
  Widget build(BuildContext context) {
    final String tipoVisita = caseData['tipoVisita'] ?? 'Visita Caso Singolo';
    const Color primaryGreen = Color(0xFF008240); // Verde Ufficiale Tor Vergata

    // --- COSTRUZIONE DINAMICA DELLE TAB ---
    List<Widget> tabs = [
      const Tab(icon: Icon(FontAwesomeIcons.fileMedical, size: 16), text: 'Dati & Anamnesi')
    ];
    // Usiamo una lista di viste wrappate nel container web
    List<Widget> views = [
      _buildWebContainer(_buildAnamnesiView())
    ];

    if (tipoVisita == 'Visita Caso Singolo') {
      tabs.add(const Tab(icon: Icon(FontAwesomeIcons.heartPulse, size: 16), text: 'EOG'));
      views.add(_buildWebContainer(_buildEogView()));

      tabs.add(const Tab(icon: Icon(FontAwesomeIcons.microscope, size: 16), text: 'EOP & Lab'));
      views.add(_buildWebContainer(_buildEopView()));

    } else if (tipoVisita == 'Valutazione Mandria (Classyfarm)') {
      tabs.add(const Tab(icon: Icon(FontAwesomeIcons.cow, size: 16), text: 'Classyfarm'));
      views.add(_buildWebContainer(_buildClassyfarmView()));

    } else if (tipoVisita == 'Intervento/Profilassi di Mandria') {
      tabs.add(const Tab(icon: Icon(FontAwesomeIcons.syringe, size: 16), text: 'Intervento'));
      views.add(_buildWebContainer(_buildInterventoView()));
    }

    // Tab Finale sempre presente
    tabs.add(const Tab(icon: Icon(FontAwesomeIcons.fileSignature, size: 16), text: 'Referto & Azioni'));
    views.add(_buildWebContainer(_buildConclusionView(context, primaryGreen)));

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        backgroundColor: Colors.grey[50], // Sfondo neutro per far risaltare il "foglio"
        appBar: AppBar(
          title: Row(
            children: [
              Text('Revisione: $tipoVisita', style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                child: Text(caseData['studentName'] ?? 'Studente', style: const TextStyle(fontSize: 12)),
              )
            ],
          ),
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          centerTitle: false,
          bottom: TabBar(
            tabs: tabs,
            isScrollable: true,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: TabBarView(children: views),
      ),
    );
  }

  // --- HELPER LAYOUT WEB ---
  // Centra il contenuto e limita la larghezza massima per leggibilità su PC
  Widget _buildWebContainer(Widget child) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000), // Larghezza massima ottimizzata
        child: Card(
          margin: const EdgeInsets.all(24),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: child, // Il contenuto è già scrollable internamente (SingleChildScrollView)
        ),
      ),
    );
  }

  // --- VISTA 1: ANAMNESI ---
  Widget _buildAnamnesiView() {
    final anamnesi = caseData['anamnesi'] as Map<String, dynamic>? ?? {};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Dati Identificativi'),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _DetailRow('Studente', '${caseData['studentName']}\n${caseData['studentEmail']}')),
            Expanded(child: _DetailRow('Data Creazione', _formatDate(caseData['createdAt']))),
          ],
        ),
        const Divider(height: 32),
        Row(
          children: [
            Expanded(child: _DetailRow('Paziente / ID', caseData['patientName'] ?? caseData['patientId'])),
            Expanded(child: _DetailRow('Specie', caseData['specie'])),
            Expanded(child: _DetailRow('Luogo', caseData['luogo'])),
          ],
        ),
        const SizedBox(height: 24),
        _buildSectionTitle('Anamnesi'),
        _DetailRow('Motivo della Visita', caseData['motivoVisita']),
        _DetailRow('Sintomatologia', anamnesi['sintomatologia']),
        _DetailRow('Storia Recente', anamnesi['storiaRecente'], isMultiLine: true),
        _DetailRow('Trattamenti Pregressi', anamnesi['trattamenti']),
        _DetailRow('Note Anamnestiche', anamnesi['noteLibere'], isMultiLine: true),
      ]),
    );
  }

  // --- VISTA: EOG ---
  Widget _buildEogView() {
    final eog = caseData['eog'] as Map<String, dynamic>? ?? {};
    final linfonodi = eog['linfonodi'] as Map<String, dynamic>? ?? {};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Esame Obiettivo Generale'),
        const SizedBox(height: 16),
        // Parametri Vitali in Grid/Row con sfondo leggero
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            Expanded(child: _DetailRow('Temperatura', '${eog['temperatura'] ?? '-'} °C')),
            Expanded(child: _DetailRow('Freq. Cardiaca', '${eog['fc'] ?? '-'} bpm')),
            Expanded(child: _DetailRow('Freq. Respiratoria', '${eog['fr'] ?? '-'} apm')),
          ]),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: _DetailRow('BCS', '${eog['bcs'] ?? '-'} /5')),
          Expanded(child: _DetailRow('TRC', '${eog['trc'] ?? '-'} sec')),
          Expanded(child: _DetailRow('Mucose', eog['mucose'])),
        ]),
        const Divider(height: 32),
        _DetailRow('Stato Sensorio', eog['statoSensorio']),
        _DetailRow('Atteggiamento', eog['atteggiamento']),
        _DetailRow('Note EOG', eog['noteFinali'], isMultiLine: true),
        const SizedBox(height: 24),
        _buildSectionTitle('Linfonodi Esplorati'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200), borderRadius: BorderRadius.circular(8)),
          child: Text(
              linfonodi.entries.isEmpty ? "Nessun linfonodo segnalato." : linfonodi.entries.map((e) => '• ${e.key}: ${e.value}').join('\n'),
              style: const TextStyle(height: 1.6)
          ),
        ),
      ]),
    );
  }

  // --- VISTA: EOP & COLLATERALI ---
  Widget _buildEopView() {
    final collaterali = caseData['collaterali'] as Map<String, dynamic>? ?? {};
    final eopCompletati = caseData['eopCompletati'] as Map<String, dynamic>? ?? {};

    List<String> fatti = [];
    eopCompletati.forEach((k, v) { if(v == true) fatti.add(k.toUpperCase()); });

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Esami Obiettivi Particolari (EOP)'),
        if (fatti.isEmpty)
          const Text('Nessun EOP specifico segnalato.', style: TextStyle(color: Colors.grey))
        else
          Wrap(spacing: 8, runSpacing: 8, children: fatti.map((e) => Chip(label: Text(e), backgroundColor: Colors.teal.shade50, labelStyle: TextStyle(color: Colors.teal.shade900))).toList()),

        const Divider(height: 32),
        _buildSectionTitle('Esami Collaterali'),
        _DetailRow('Referto Manuale', collaterali['refertoManuale'], isMultiLine: true),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.orange.shade100)),
          child: const Row(
            children: [
              Icon(Icons.attachment, color: Colors.orange),
              SizedBox(width: 12),
              Text('File Allegati (WIP): Immagini e PDF saranno visibili qui.', style: TextStyle(color: Colors.orange)),
            ],
          ),
        ),
      ]),
    );
  }

  // --- VISTA: CLASSYFARM ---
  Widget _buildClassyfarmView() {
    final classyfarm = caseData['classyfarm'] as Map<String, dynamic>? ?? {};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Valutazione Benessere (Classyfarm)'),
        _DetailRow('Indirizzo Produttivo', classyfarm['indirizzoProduttivo']),
        const Divider(height: 32),
        const Text('Risultati Checklist (Esempio):', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 16),
        // Esempio visualizzazione dati
        _DetailRow('Lotta Infestanti', classyfarm['demo_pestControl']),
        _DetailRow('Ispezioni Frequenza', classyfarm['demo_ispezioniBovini']),
      ]),
    );
  }

  // --- VISTA: INTERVENTO ---
  Widget _buildInterventoView() {
    final intervento = caseData['intervento'] as Map<String, dynamic>? ?? {};
    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Dati Intervento/Profilassi'),
        Row(children: [
          Expanded(child: _DetailRow('Numero Animali', intervento['numAnimali'])),
          Expanded(child: _DetailRow('BCS Mandria', intervento['bcsMandria'])),
        ]),
        const SizedBox(height: 16),
        _DetailRow('Gruppi Coinvolti', intervento['gruppi']),
        const Divider(height: 32),
        _DetailRow('Terapie / Vaccinazioni', intervento['terapie'], isMultiLine: true),
        _DetailRow('Note Operative', intervento['note'], isMultiLine: true),
      ]),
    );
  }

  // --- VISTA: CONCLUSIONE (Con Azioni) ---
  Widget _buildConclusionView(BuildContext context, Color primaryColor) {
    final diagnosi = caseData['diagnosi_terapia'] as Map<String, dynamic>? ?? {};
    final ricovero = diagnosi['ricovero'] as Map<String, dynamic>? ?? {};
    final bool isRicoverato = ricovero['isRicoverato'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _buildSectionTitle('Diagnosi e Terapia'),
        _DetailRow('Diagnosi Codificata (SNOMED)', diagnosi['diagnosiCodificata']),
        _DetailRow('Diagnosi Libera / Lista Problemi', diagnosi['diagnosiLibera'], isMultiLine: true),
        const Divider(height: 24),
        _DetailRow('Terapia Impostata', diagnosi['terapia'], isMultiLine: true),

        Container(
          margin: const EdgeInsets.symmetric(vertical: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: isRicoverato ? Colors.red.shade50 : Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isRicoverato ? Colors.red.shade200 : Colors.green.shade200)
          ),
          child: Row(
            children: [
              Icon(isRicoverato ? FontAwesomeIcons.bedPulse : Icons.check_circle, color: isRicoverato ? Colors.red : Colors.green),
              const SizedBox(width: 12),
              Text(
                  isRicoverato
                      ? 'Paziente Ricoverato (Dimissione prevista: ${_formatDate(ricovero['dataDimissione'])})'
                      : 'Paziente Non Ricoverato / Dimesso',
                  style: TextStyle(fontWeight: FontWeight.bold, color: isRicoverato ? Colors.red.shade800 : Colors.green.shade800)
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          width: double.infinity,
          decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300)
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('REFERTO FINALE:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            Text(diagnosi['refertoFinale'] ?? 'Nessun referto inserito.', style: const TextStyle(fontSize: 16, height: 1.5)),
          ]),
        ),

        const SizedBox(height: 40),
        const Divider(thickness: 2),
        const SizedBox(height: 24),

        const Text('AZIONI DOCENTE:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.cancel, color: Colors.red),
              label: const Text('RIFIUTA (Da Revisionare)', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                side: const BorderSide(color: Colors.red),
              ),
              onPressed: () {
                // Aggiornato: coerenza con l'ecosistema
                caseRef.update({'status': 'Da Revisionare'});
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Caso rifiutato e rimandato allo studente.')));
              },
            ),
            const SizedBox(width: 24),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle, color: Colors.white),
              label: const Text('APPROVA E CHIUDI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                elevation: 4,
              ),
              onPressed: () {
                // Aggiornato: coerenza con l'ecosistema
                caseRef.update({'status': 'Approvato'});
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Caso approvato e archiviato!')));
              },
            ),
          ],
        )
      ]),
    );
  }

  // --- HELPERS DI STILE ---
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF008240))), // Verde Tor Vergata
    );
  }

  Widget _DetailRow(String label, String? value, {bool isMultiLine = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(value ?? '-', style: const TextStyle(fontSize: 16, height: 1.4, color: Colors.black87)),
        ],
      ),
    );
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'N/D';
    return DateFormat('dd/MM/yyyy').format((timestamp as Timestamp).toDate());
  }
}