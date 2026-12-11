import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

/// Opens the dedicated Medical Intake & Identity editor route.
Future<void> openMedicalProfileEditor(
  BuildContext context,
  VabcAppState state,
) {
  return Navigator.of(context).push<void>(
    CupertinoPageRoute<void>(
      builder: (_) => MedicalProfileEditorScreen(state: state),
    ),
  );
}

/// Chunked 3-group editor for identity, allergies, vaccines & emergency contact.
class MedicalProfileEditorScreen extends StatefulWidget {
  const MedicalProfileEditorScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<MedicalProfileEditorScreen> createState() =>
      _MedicalProfileEditorScreenState();
}

class _MedicalProfileEditorScreenState
    extends State<MedicalProfileEditorScreen> {
  static const List<String> _allergyOptions = <String>[
    'None Known',
    'Penicillin',
    'Tetanus Toxoid',
    'Equine Serum (ERIG)',
    'Egg Protein',
    'Latex',
  ];

  static const List<String> _conditionOptions = <String>[
    'Asthma',
    'Diabetes',
    'Hypertension',
    'Immunocompromised',
    'Pregnant / Breastfeeding',
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _bloodTypeCtrl;
  late final TextEditingController _emergencyNameCtrl;
  late final TextEditingController _emergencyPhoneCtrl;
  late final TextEditingController _tetanusCtrl;
  late final TextEditingController _medsCtrl;
  late final TextEditingController _otherAllergyCtrl;
  late final TextEditingController _priorRabiesCtrl;

  late String _sex;
  late bool _hasPriorRabies;
  late Set<String> _selectedAllergies;
  late Set<String> _selectedConditions;

  @override
  void initState() {
    super.initState();
    final p = widget.state.patient;
    final m = widget.state.medicalInfo;
    _nameCtrl = TextEditingController(text: p.fullName);
    _phoneCtrl = TextEditingController(text: p.phone);
    _addressCtrl = TextEditingController(text: p.municipality);
    _dobCtrl = TextEditingController(text: m.dateOfBirth);
    _weightCtrl = TextEditingController(text: m.weightKg.toStringAsFixed(1));
    _bloodTypeCtrl = TextEditingController(text: m.bloodType);
    _emergencyNameCtrl = TextEditingController(text: m.emergencyContactName);
    _emergencyPhoneCtrl = TextEditingController(text: m.emergencyContactPhone);
    _tetanusCtrl = TextEditingController(text: m.lastTetanusShot);
    _medsCtrl = TextEditingController(text: m.currentMedications);
    _otherAllergyCtrl = TextEditingController(text: m.otherAllergiesNotes);
    _priorRabiesCtrl = TextEditingController(text: m.priorRabiesVaccineDetails);
    _sex = m.sex;
    _hasPriorRabies = m.hasPriorRabiesVaccine;
    _selectedAllergies = m.allergies.toSet();
    _selectedConditions = m.conditions.toSet();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _dobCtrl.dispose();
    _weightCtrl.dispose();
    _bloodTypeCtrl.dispose();
    _emergencyNameCtrl.dispose();
    _emergencyPhoneCtrl.dispose();
    _tetanusCtrl.dispose();
    _medsCtrl.dispose();
    _otherAllergyCtrl.dispose();
    _priorRabiesCtrl.dispose();
    super.dispose();
  }

  void _toggleAllergy(String option) {
    setState(() {
      if (option == 'None Known') {
        _selectedAllergies = <String>{'None Known'};
        _otherAllergyCtrl.clear();
        return;
      }
      _selectedAllergies.remove('None Known');
      if (_selectedAllergies.contains(option)) {
        _selectedAllergies.remove(option);
      } else {
        _selectedAllergies.add(option);
      }
      if (_selectedAllergies.isEmpty) {
        _selectedAllergies.add('None Known');
      }
    });
  }

  void _toggleCondition(String option) {
    setState(() {
      if (_selectedConditions.contains(option)) {
        _selectedConditions.remove(option);
      } else {
        _selectedConditions.add(option);
      }
    });
  }

  Future<void> _saveMedicalInfo() async {
    final s = VabcStrings.of(context);
    final rootContext = Navigator.of(context).context;
    final parsedWeight =
        double.tryParse(_weightCtrl.text.trim()) ??
        widget.state.medicalInfo.weightKg;
    final updatedMedical = widget.state.medicalInfo.copyWith(
      dateOfBirth: _dobCtrl.text.trim(),
      sex: _sex,
      weightKg: parsedWeight,
      bloodType: _bloodTypeCtrl.text.trim().isEmpty
          ? 'Unknown'
          : _bloodTypeCtrl.text.trim(),
      emergencyContactName: _emergencyNameCtrl.text.trim(),
      emergencyContactPhone: _emergencyPhoneCtrl.text.trim(),
      allergies: _selectedAllergies.toList(),
      otherAllergiesNotes: _otherAllergyCtrl.text.trim(),
      hasPriorRabiesVaccine: _hasPriorRabies,
      priorRabiesVaccineDetails: _priorRabiesCtrl.text.trim(),
      lastTetanusShot: _tetanusCtrl.text.trim(),
      currentMedications: _medsCtrl.text.trim().isEmpty
          ? 'None'
          : _medsCtrl.text.trim(),
      conditions: _selectedConditions.toList(),
    );

    widget.state.updatePatientAndMedicalInfo(
      fullName: _nameCtrl.text,
      phone: _phoneCtrl.text,
      municipality: _addressCtrl.text,
      medicalInfo: updatedMedical,
    );

    Navigator.of(context).pop();
    if (!rootContext.mounted) return;
    await showVabcSuccessSheet(
      context: rootContext,
      title: s.medicalSavedTitle,
      subtitle: s.medicalSavedSub,
      detailLine:
          '${updatedMedical.weightKg.toStringAsFixed(1)} kg · ${updatedMedical.bloodType} · ${updatedMedical.allergiesDisplay}',
      icon: Icons.check_rounded,
      isMint: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: VabcFrostedBar(
          opacity: 0.88,
          blurSigma: 22,
          border: Border(
            bottom: BorderSide(
              color: p.border.withValues(alpha: 0.65),
              width: 0.5,
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: AppBar(
              title: Text(
                s.medicalProfileRowTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              centerTitle: true,
              backgroundColor: Colors.transparent,
            ),
          ),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, topPad + 70, 18, bottomPad + 32),
        children: <Widget>[
          VabcSectionHeader(title: s.patientIdentityHeader),
          VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(labelText: s.fullName),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _dobCtrl,
                        decoration: InputDecoration(labelText: s.dateOfBirth),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _sex,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: s.sexLabel),
                        items: <DropdownMenuItem<String>>[
                          DropdownMenuItem<String>(
                            value: 'Female',
                            child: Text(s.female),
                          ),
                          DropdownMenuItem<String>(
                            value: 'Male',
                            child: Text(s.male),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _sex = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: _weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.weightRigLabel),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _bloodTypeCtrl,
                        decoration: InputDecoration(labelText: s.bloodTypeLabel),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: s.mobileNumber),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _addressCtrl,
                  decoration: InputDecoration(labelText: s.addressMunicipality),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          VabcSectionHeader(title: s.allergiesAlertsHeader),
          VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  s.knownAllergiesTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  s.knownAllergiesSubtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _allergyOptions
                      .map(
                        (option) => SelectableBox(
                          label: s.optionLabel(option),
                          selected: _selectedAllergies.contains(option),
                          onTap: () => _toggleAllergy(option),
                        ),
                      )
                      .toList(growable: false),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _otherAllergyCtrl,
                  decoration: InputDecoration(
                    labelText: s.otherAllergiesLabel,
                    hintText: s.otherAllergiesHint,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.existingConditionsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _conditionOptions
                      .map(
                        (option) => SelectableBox(
                          label: s.optionLabel(option),
                          selected: _selectedConditions.contains(option),
                          onTap: () => _toggleCondition(option),
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          VabcSectionHeader(title: s.vaccinationMedsHeader),
          VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            setState(() => _hasPriorRabies = !_hasPriorRabies),
                        child: Text(
                          s.priorRabiesQuestion,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: p.heading,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CupertinoSwitch(
                      value: _hasPriorRabies,
                      activeTrackColor: VabcColors.cerulean,
                      inactiveTrackColor: p.surfaceSubtle,
                      onChanged: (v) => setState(() => _hasPriorRabies = v),
                    ),
                  ],
                ),
                VabcAnimatedSize(
                  child: _hasPriorRabies
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: TextField(
                            controller: _priorRabiesCtrl,
                            decoration: InputDecoration(
                              labelText: s.priorRabiesDetailsLabel,
                              hintText: s.priorRabiesDetailsHint,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tetanusCtrl,
                  decoration: InputDecoration(labelText: s.lastTetanusLabel),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _medsCtrl,
                  decoration: InputDecoration(labelText: s.currentMedsLabel),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyNameCtrl,
                  decoration: InputDecoration(labelText: s.emergencyNameLabel),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _emergencyPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: s.emergencyPhoneLabel),
                ),
                const SizedBox(height: 16),
                TactileButton(
                  heavyHaptic: true,
                  child: ElevatedButton.icon(
                    onPressed: _saveMedicalInfo,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                    ),
                    icon: const Icon(Icons.save_outlined),
                    label: Text(s.saveMedicalInfo),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
