import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class ManageUsersWeb extends StatefulWidget {
  const ManageUsersWeb({super.key});

  @override
  State<ManageUsersWeb> createState() => _ManageUsersWebState();
}

class _ManageUsersWebState extends State<ManageUsersWeb> {
  String _searchQuery = "";
  String _roleFilter = "Tutti";
  final Color primaryGreen = const Color(0xFF008240);

  Widget _buildFilterChip(String label) {
    bool isSelected = _roleFilter == label;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() => _roleFilter = label);
      },
      backgroundColor: Colors.white,
      selectedColor: primaryGreen.withOpacity(0.2),
      labelStyle: TextStyle(
          color: isSelected ? primaryGreen : Colors.black87,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
      ),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: isSelected ? primaryGreen : Colors.grey.shade300)
      ),
      checkmarkColor: primaryGreen,
    );
  }

  Color _getRoleColor(String role) {
    switch(role) {
      case 'Admin': return Colors.red;
      case 'Docente': return primaryGreen;
      case 'Tutor Aziendale': return Colors.purple;
      case 'Laureato': return Colors.blueGrey;
      default: return Colors.blue;
    }
  }

  void _showEditUserDialog(BuildContext context, DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    String selectedRole = data['role'] ?? 'Studente';
    final annoCtrl = TextEditingController(text: (data['annoDiCorso'] ?? 1).toString());

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
            builder: (context, setState) {
              return AlertDialog(
                title: Row(
                  children: [
                    const Icon(Icons.manage_accounts, color: Colors.blueGrey),
                    const SizedBox(width: 12),
                    const Text('Modifica Profilo'),
                  ],
                ),
                content: SizedBox(
                  width: 400,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Utente: ${data['email']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                      const SizedBox(height: 24),
                      DropdownButtonFormField<String>(
                        value: selectedRole,
                        decoration: InputDecoration(
                            labelText: 'Ruolo Assegnato',
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            filled: true,
                            fillColor: Colors.grey[50]
                        ),
                        items: ['Studente', 'Docente', 'Tutor Aziendale', 'Laureato', 'Erasmus', 'Alumnus Erasmus', 'Admin']
                            .map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                        onChanged: (v) => setState(() => selectedRole = v!),
                      ),
                      const SizedBox(height: 16),

                      if (selectedRole == 'Studente' || selectedRole == 'Erasmus')
                        TextField(
                          controller: annoCtrl,
                          decoration: InputDecoration(
                              labelText: 'Anno di Corso (1-6)',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                              filled: true,
                              fillColor: Colors.grey[50],
                              prefixIcon: const Icon(Icons.school)
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annulla')),
                  ElevatedButton(
                    onPressed: () {
                      doc.reference.update({
                        'role': selectedRole,
                        'annoDiCorso': int.tryParse(annoCtrl.text) ?? 1,
                      });
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profilo utente aggiornato con successo.')));
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: primaryGreen, foregroundColor: Colors.white),
                    child: const Text('Salva Modifiche'),
                  ),
                ],
              );
            }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gestione Utenti', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blueGrey[800])),
                const SizedBox(height: 8),
                Text('Gestione anagrafica, ruoli e permessi.', style: TextStyle(fontSize: 16, color: Colors.grey[600])),
              ],
            ),
            SizedBox(
              width: 300,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Cerca per nome o email...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChip("Tutti"),
              const SizedBox(width: 8),
              _buildFilterChip("Studente"),
              const SizedBox(width: 8),
              _buildFilterChip("Docente"),
              const SizedBox(width: 8),
              _buildFilterChip("Tutor Aziendale"),
              const SizedBox(width: 8),
              _buildFilterChip("Admin"),
            ],
          ),
        ),
        const SizedBox(height: 24),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('users').orderBy('email').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text("Errore caricamento dati."));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

              var users = snapshot.data!.docs.where((doc) {
                final data = doc.data() as Map<String, dynamic>;
                final String email = (data['email'] ?? '').toLowerCase();
                final String nome = '${data['nome'] ?? ''} ${data['cognome'] ?? ''}'.toLowerCase();
                final String ruolo = data['role'] ?? 'Studente';

                if (_roleFilter != "Tutti" && ruolo != _roleFilter) return false;
                if (_searchQuery.isNotEmpty && !email.contains(_searchQuery) && !nome.contains(_searchQuery)) {
                  return false;
                }

                return true;
              }).toList();

              if (users.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.filter_list_off, size: 48, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text('Nessun utente trovato.', style: TextStyle(color: Colors.grey[500])),
                    ],
                  ),
                );
              }

              return Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade200)),
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.grey.shade200),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(Colors.grey[100]),
                        dataRowMinHeight: 60,
                        dataRowMaxHeight: 70,
                        columns: const [
                          DataColumn(label: Text('UTENTE', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('RUOLO', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('ANNO', style: TextStyle(fontWeight: FontWeight.bold))),
                          DataColumn(label: Text('AZIONI', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                        rows: users.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final String email = data['email'] ?? 'N/D';
                          final String nome = '${data['nome'] ?? ''} ${data['cognome'] ?? ''}'.trim();
                          final String displayNome = nome.isEmpty ? 'Utente Senza Nome' : nome;
                          final String ruolo = data['role'] ?? 'Studente';
                          final int anno = data['annoDiCorso'] ?? 1;

                          return DataRow(cells: [
                            DataCell(
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: _getRoleColor(ruolo).withOpacity(0.2),
                                    child: Icon(FontAwesomeIcons.user, size: 14, color: _getRoleColor(ruolo)),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(displayNome, style: const TextStyle(fontWeight: FontWeight.bold)),
                                      Text(email, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: _getRoleColor(ruolo).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: _getRoleColor(ruolo).withOpacity(0.3))
                                  ),
                                  child: Text(ruolo, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _getRoleColor(ruolo))),
                                )
                            ),
                            DataCell(Text(ruolo == 'Studente' ? '$anno° Anno' : '-')),
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.edit_note, color: Colors.blueGrey),
                                tooltip: "Modifica Ruolo",
                                onPressed: () => _showEditUserDialog(context, doc),
                              ),
                            ),
                          ]);
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}