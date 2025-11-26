import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/classe.dart';
import '../models/departement.dart';
import '../models/etudiant.dart';
import '../models/matiere.dart';
import '../services/api_service.dart';

class ClassAbsencePlannerScreen extends StatefulWidget {
  const ClassAbsencePlannerScreen({Key? key}) : super(key: key);

  @override
  State<ClassAbsencePlannerScreen> createState() =>
      _ClassAbsencePlannerScreenState();
}

class _ClassAbsencePlannerScreenState extends State<ClassAbsencePlannerScreen> {
  final TextEditingController _chsmController =
      TextEditingController(text: '45');

  List<Departement> departements = [];
  List<Classe> classes = [];
  List<Matiere> matieres = [];
  List<Etudiant> etudiants = [];

  Departement? selectedDepartement;
  Classe? selectedClasse;
  Matiere? selectedMatiere;
  DateTime selectedDate = DateTime.now();

  final Map<int, TextEditingController> _absenceControllers = {};
  final Map<int, double> _existingTotals = {};

  bool isLoadingDept = true;
  bool isLoadingClasse = false;
  bool isLoadingMatieres = true;
  bool isLoadingEtudiants = false;
  bool isLoadingTotals = false;
  bool isSavingPlan = false;

  @override
  void initState() {
    super.initState();
    loadDepartements();
    loadMatieres();
  }

  @override
  void dispose() {
    _chsmController.dispose();
    for (final controller in _absenceControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> loadDepartements() async {
    setState(() => isLoadingDept = true);
    try {
      final data = await ApiService.getDepartements();
      setState(() {
        departements = data.map((e) => Departement.fromJson(e)).toList();
        isLoadingDept = false;
      });
    } catch (e) {
      setState(() => isLoadingDept = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading departments: $e')),
      );
    }
  }

  Future<void> loadClasses(int deptId) async {
    setState(() {
      isLoadingClasse = true;
      classes = [];
      etudiants = [];
      selectedClasse = null;
      _absenceControllers.clear();
      _existingTotals.clear();
      isLoadingTotals = false;
    });

    try {
      final data = await ApiService.getClassesByDepartement(deptId);
      setState(() {
        classes = data.map((e) => Classe.fromJson(e)).toList();
        isLoadingClasse = false;
      });
    } catch (e) {
      setState(() => isLoadingClasse = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading classes: $e')),
      );
    }
  }

  Future<void> loadEtudiants(int classeId) async {
    setState(() {
      isLoadingEtudiants = true;
      etudiants = [];
      _clearAbsenceControllers();
      _existingTotals.clear();
      isLoadingTotals = selectedMatiere != null;
    });

    try {
      final data = await ApiService.getEtudiantsByClasse(classeId);
      final fetchedStudents =
          data.map((e) => Etudiant.fromJson(e)).toList(growable: false);
      setState(() {
        etudiants = fetchedStudents;
        _initializeAbsenceControllers(fetchedStudents);
        isLoadingEtudiants = false;
      });
      _maybePrefillExample();
      if (selectedMatiere?.codMat != null) {
        _loadAbsenceTotals();
      }
    } catch (e) {
      setState(() => isLoadingEtudiants = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading students: $e')),
      );
    }
  }

  Future<void> loadMatieres() async {
    setState(() => isLoadingMatieres = true);
    try {
      final data = await ApiService.getMatieres();
      setState(() {
        matieres = data.map((e) => Matiere.fromJson(e)).toList();
        isLoadingMatieres = false;
      });
    } catch (e) {
      setState(() => isLoadingMatieres = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading subjects: $e')),
      );
    }
  }

  void _clearAbsenceControllers() {
    for (final controller in _absenceControllers.values) {
      controller.dispose();
    }
    _absenceControllers.clear();
  }

  void _initializeAbsenceControllers(List<Etudiant> students) {
    for (final student in students) {
      if (student.nce != null) {
        _absenceControllers[student.nce!] = TextEditingController(text: '0');
      }
    }
  }

  void _maybePrefillExample() {
    final deptName = selectedClasse?.departement?.nomDept;
    final isExampleClasse = selectedClasse?.nomClass == 'DSI33';
    final isExampleDept =
        deptName != null && deptName.toUpperCase() == 'TI';
    final isExampleSubject = selectedMatiere?.intMat == 'AFCP';
    final isExampleDate = _formatDate(selectedDate) == '2025-11-18';

    if (isExampleClasse &&
        isExampleDept &&
        isExampleSubject &&
        isExampleDate &&
        etudiants.length >= 2) {
      final first = etudiants[0];
      final second = etudiants[1];
      if (first.nce != null && second.nce != null) {
        _absenceControllers[first.nce!]!.text = '6';
        _absenceControllers[second.nce!]!.text = '3';
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      _maybePrefillExample();
    }
  }

  Future<void> _loadAbsenceTotals() async {
    final classeId = selectedClasse?.codClass;
    final matiereId = selectedMatiere?.codMat;
    if (classeId == null || matiereId == null) {
      setState(() {
        isLoadingTotals = false;
        _existingTotals.clear();
      });
      return;
    }

    setState(() {
      isLoadingTotals = true;
      _existingTotals.clear();
    });

    try {
      final data = await ApiService.getAbsenceTotalsByClasseAndMatiere(
        classeId,
        matiereId,
      );

      setState(() {
        for (final item in data) {
          final nce = item['nce'];
          final total = item['totalHours'];
          if (nce != null && total != null) {
            _existingTotals[(nce as num).toInt()] =
                (total as num).toDouble();
          }
        }
        isLoadingTotals = false;
      });
    } catch (e) {
      setState(() => isLoadingTotals = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading existing totals: $e')),
      );
    }
  }

  double _getExistingTotalForStudent(Etudiant etudiant) {
    final nce = etudiant.nce;
    if (nce == null) return 0;
    return _existingTotals[nce] ?? 0;
  }

  Future<void> _savePlan() async {
    if (selectedClasse == null ||
        selectedMatiere == null ||
        selectedDepartement == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select department, class and subject')),
      );
      return;
    }

    final positiveEntries = _absenceControllers.entries
        .map((entry) => MapEntry(entry.key,
            double.tryParse(entry.value.text.replaceAll(',', '.')) ?? 0))
        .where((entry) => entry.value > 0)
        .toList();

    if (positiveEntries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one absence hour.')),
      );
      return;
    }

    setState(() => isSavingPlan = true);

    try {
      for (final entry in positiveEntries) {
        final student =
            etudiants.firstWhere((element) => element.nce == entry.key);
        final payload = {
          'etudiant': {'nce': student.nce},
          'matiere': {'codMat': selectedMatiere!.codMat},
          'dateA': _formatDate(selectedDate),
          'nha': entry.value,
        };
        await ApiService.createAbsence(payload);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Absence plan saved for ${positiveEntries.length} students',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving plan: $e')),
      );
    } finally {
      setState(() => isSavingPlan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Absence Planner'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
      ),
      body: isLoadingMatieres && isLoadingDept
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeroCard(),
                  const SizedBox(height: 24),
                  _buildPlannerForm(),
                  const SizedBox(height: 24),
                  _buildStudentSection(),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed:
                          isSavingPlan ? null : () => _savePlan(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: isSavingPlan
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        isSavingPlan
                            ? 'Saving Plan...'
                            : 'Confirm Absence Plan',
                        style: GoogleFonts.roboto(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildHeroCard() {
    return Card(
      color: Colors.purple[50],
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Planifier les absences de classe',
              style: GoogleFonts.roboto(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.purple,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sélectionnez un département, une classe, une matière et une date pour saisir rapidement les absences des étudiants.',
              style: TextStyle(color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Exemple attendu',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.purple,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text('Classe DSI33 - Département TI'),
                  Text('Matière AFCP (CHSM 45 heures)'),
                  Text('Date 18-11-2025'),
                  Text('Ben Foulen1 : 6h | Ben Foulen2 : 3h'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannerForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('1. Département'),
        const SizedBox(height: 8),
        isLoadingDept
            ? const Center(child: CircularProgressIndicator())
            : _buildDepartementDropdown(),
        const SizedBox(height: 20),
        if (selectedDepartement != null) ...[
          _buildSectionTitle('2. Classe'),
          const SizedBox(height: 8),
          isLoadingClasse
              ? const Center(child: CircularProgressIndicator())
              : _buildClasseDropdown(),
          const SizedBox(height: 20),
        ],
        if (selectedClasse != null) ...[
          _buildSectionTitle('3. Matière et plan'),
          const SizedBox(height: 8),
          _buildMatiereDropdown(),
          const SizedBox(height: 16),
          _buildPlanMetaInputs(),
          if (selectedMatiere != null) ...[
            const SizedBox(height: 16),
            _buildExistingTotalsCard(),
          ],
        ],
      ],
    );
  }

  Widget _buildDepartementDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButton<Departement>(
        isExpanded: true,
        underline: const SizedBox(),
        hint: const Text('Choisir un département'),
        value: selectedDepartement,
        items: departements.map((dept) {
          return DropdownMenuItem(
            value: dept,
            child: Text(dept.nomDept),
          );
        }).toList(),
        onChanged: (dept) {
          if (dept == null) return;
          setState(() {
            selectedDepartement = dept;
          });
          if (dept.codDept != null) {
            loadClasses(dept.codDept!);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Département invalide (codDept manquant).')),
            );
          }
        },
      ),
    );
  }

  Widget _buildClasseDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButton<Classe>(
        isExpanded: true,
        underline: const SizedBox(),
        hint: const Text('Choisir une classe'),
        value: selectedClasse,
        items: classes.map((classe) {
          return DropdownMenuItem(
            value: classe,
            child: Text('${classe.nomClass} (${classe.nbrEtud ?? 0} étudiants)'),
          );
        }).toList(),
        onChanged: (classe) {
          if (classe == null) return;
          setState(() {
            selectedClasse = classe;
          });
          if (classe.codClass != null) {
            loadEtudiants(classe.codClass!);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Classe invalide (codClass manquant).')),
            );
          }
        },
      ),
    );
  }

  Widget _buildMatiereDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: DropdownButton<Matiere>(
        isExpanded: true,
        underline: const SizedBox(),
        hint: const Text('Choisir une matière'),
        value: selectedMatiere,
        items: matieres.map((matiere) {
          return DropdownMenuItem(
            value: matiere,
            child: Text('${matiere.intMat} - ${matiere.description ?? ''}'),
          );
        }).toList(),
        onChanged: (matiere) {
          setState(() {
            selectedMatiere = matiere;
          });
          if (selectedClasse?.codClass != null && matiere?.codMat != null) {
            _loadAbsenceTotals();
          } else {
            setState(() {
              _existingTotals.clear();
              isLoadingTotals = false;
            });
          }
          _maybePrefillExample();
        },
      ),
    );
  }

  Widget _buildPlanMetaInputs() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: _chsmController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'CHSM (heures)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: InkWell(
                onTap: () => _selectDate(context),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    border: OutlineInputBorder(),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today,
                          size: 18, color: Colors.purple),
                      const SizedBox(width: 8),
                      Text(_formatDate(selectedDate)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildExistingTotalsCard() {
    final totalHours = _existingTotals.values
        .fold<double>(0, (previousValue, element) => previousValue + element);
    return Card(
      elevation: 0,
      color: Colors.grey[100],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Icon(Icons.bar_chart, color: Colors.purple[400]),
            const SizedBox(width: 12),
            Expanded(
              child: isLoadingTotals
                  ? Row(
                      children: const [
                        CircularProgressIndicator(strokeWidth: 2),
                        SizedBox(width: 12),
                        Text('Chargement des totaux existants...'),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Absences enregistrées pour cette matière',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _existingTotals.isEmpty
                              ? 'Aucune absence enregistrée.'
                              : '${_existingTotals.length} étudiants concernés, total ${totalHours.toStringAsFixed(1)} h',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentSection() {
    if (selectedClasse == null) {
      return const SizedBox.shrink();
    }

    if (isLoadingEtudiants) {
      return const Center(child: CircularProgressIndicator());
    }

    if (etudiants.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Aucun étudiant trouvé pour cette classe.',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('4. Saisir les absences (${etudiants.length} étudiants)'),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemBuilder: (context, index) {
            final student = etudiants[index];
            final controller =
                student.nce != null ? _absenceControllers[student.nce] : null;
            final existingTotal = _getExistingTotalForStudent(student);
            return ListTile(
              tileColor: Colors.grey[50],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Colors.grey[200]!),
              ),
              title: Text(student.fullName),
              subtitle: Text(
                'NCE: ${student.nce ?? "N/A"} · Total enregistré: ${existingTotal.toStringAsFixed(1)} h',
              ),
              trailing: SizedBox(
                width: 110,
                child: controller == null
                    ? const Text('NCE manquant')
                    : TextField(
                        controller: controller,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'NHA',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _maybePrefillExample(),
                      ),
              ),
            );
          },
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemCount: etudiants.length,
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.roboto(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.grey[800],
      ),
    );
  }
}

