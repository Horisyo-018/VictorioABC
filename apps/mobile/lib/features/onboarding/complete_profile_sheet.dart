import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

Future<void> showCompleteProfileSheet(
  BuildContext context,
  VabcAppState state,
) {
  return showVabcSheet<void>(
    context: context,
    backgroundColor: VabcColors.of(context).surface,
    builder: (_) => CompleteProfileSheet(state: state),
  );
}

class CompleteProfileSheet extends StatefulWidget {
  const CompleteProfileSheet({required this.state, super.key});

  final VabcAppState state;

  @override
  State<CompleteProfileSheet> createState() => _CompleteProfileSheetState();
}

class _CompleteProfileSheetState extends State<CompleteProfileSheet> {
  int _step = 0;
  bool _includeDependents = false;
  bool _consentAccepted = true;
  bool _saving = false;
  String? _error;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _iceNameCtrl;
  late final TextEditingController _icePhoneCtrl;
  late final TextEditingController _weightCtrl;
  final TextEditingController _childNameCtrl = TextEditingController();
  final TextEditingController _childAgeCtrl = TextEditingController();

  String _sex = 'Female';
  String _bloodType = 'O+';
  String _childRelationship = 'Child';

  @override
  void initState() {
    super.initState();
    final p = widget.state.patient;
    final m = widget.state.medicalInfo;
    _nameCtrl = TextEditingController(text: p.fullName);
    _phoneCtrl = TextEditingController(text: p.phone);
    _dobCtrl = TextEditingController(text: m.dateOfBirth);
    _cityCtrl = TextEditingController(text: p.municipality);
    _iceNameCtrl = TextEditingController(text: m.emergencyContactName);
    _icePhoneCtrl = TextEditingController(text: m.emergencyContactPhone);
    _weightCtrl = TextEditingController(
      text: m.weightKg > 0 ? m.weightKg.toStringAsFixed(0) : '56',
    );
    _sex = m.sex.isNotEmpty ? m.sex : 'Female';
    _bloodType = m.bloodType.isNotEmpty ? m.bloodType : 'O+';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _dobCtrl.dispose();
    _cityCtrl.dispose();
    _iceNameCtrl.dispose();
    _icePhoneCtrl.dispose();
    _weightCtrl.dispose();
    _childNameCtrl.dispose();
    _childAgeCtrl.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_nameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _dobCtrl.text.trim().isEmpty ||
        _icePhoneCtrl.text.trim().isEmpty) {
      setState(() {
        _error =
            'Please fill in your name, mobile number, date of birth, and emergency contact number.';
      });
      return;
    }
    if (!_consentAccepted) {
      setState(() {
        _error = 'Please accept the RA 10173 Data Privacy consent to continue.';
      });
      return;
    }
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  Future<void> _submit({required bool finishLater}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    FamilyDependent? firstDep;
    if (!finishLater &&
        _includeDependents &&
        _childNameCtrl.text.trim().isNotEmpty) {
      final age = int.tryParse(_childAgeCtrl.text.trim()) ?? 7;
      firstDep = FamilyDependent(
        id: '',
        dependentUid: '',
        fullName: _childNameCtrl.text.trim(),
        relationship: _childRelationship,
        ageYears: age,
        sex: 'Male',
      );
    }

    await widget.state.completeProfileSetup(
      fullName: _nameCtrl.text,
      phone: _phoneCtrl.text,
      municipality: _cityCtrl.text,
      dateOfBirth: _dobCtrl.text,
      sex: _sex,
      emergencyContactName: _iceNameCtrl.text.trim().isEmpty
          ? 'Emergency Contact'
          : _iceNameCtrl.text.trim(),
      emergencyContactPhone: _icePhoneCtrl.text,
      bloodType: _bloodType,
      weightKg: double.tryParse(_weightCtrl.text.trim()) ?? 56.0,
      firstDependent: firstDep,
      markCompleted: !finishLater,
    );

    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VabcSheetChrome(
              title: 'Complete Your Patient Profile',
              subtitle: _step == 0
                  ? 'Step 1 of 2 · Required clinical identity & ICE contact'
                  : 'Step 2 of 2 · Medical baseline & family dependents',
              leading: VabcTintedIconBox(
                icon: CupertinoIcons.person_crop_circle_badge_checkmark,
                size: 38,
                radius: 10,
                backgroundColor: p.ceruleanSoft,
                iconColor: p.ceruleanText,
              ),
            ),
            const SizedBox(height: 12),
            if (_step == 0) ...<Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('Just Myself'),
                    selected: !_includeDependents,
                    onSelected: (_) =>
                        setState(() => _includeDependents = false),
                  ),
                  ChoiceChip(
                    label: const Text('Myself + Child / Family Dependents'),
                    selected: _includeDependents,
                    onSelected: (_) =>
                        setState(() => _includeDependents = true),
                  ),
                ],
              ),
              if (_includeDependents) ...<Widget>[
                const SizedBox(height: 8),
                AccentInfoStrip(
                  accentColor: p.ceruleanText,
                  backgroundColor: p.ceruleanSoft,
                  child: Text(
                    'Children under 18 cannot create their own accounts — add them under your guardian pass in Step 2.',
                    style: TextStyle(fontSize: 12, color: p.heading),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number',
                  hintText: '+63 917 555 0148',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _dobCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Date of Birth',
                        hintText: 'May 14, 1998',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _sex,
                      decoration: const InputDecoration(labelText: 'Sex'),
                      items: const <String>['Female', 'Male']
                          .map(
                            (v) => DropdownMenuItem<String>(
                              value: v,
                              child: Text(v),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _sex = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'City / Municipality',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _iceNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Emergency Contact',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _icePhoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'ICE Phone',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _consentAccepted,
                onChanged: (v) =>
                    setState(() => _consentAccepted = v ?? false),
                title: const Text(
                  'I consent to clinical record processing under RA 10173 (Data Privacy Act).',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
              if (_error != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.cat3Fg,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => _submit(finishLater: true),
                      child: const Text('Finish Later'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saving ? null : _nextStep,
                      child: const Text('Continue'),
                    ),
                  ),
                ],
              ),
            ] else ...<Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _weightCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Weight (kg)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _bloodType,
                      decoration:
                          const InputDecoration(labelText: 'Blood Type'),
                      items: const <String>[
                        'O+',
                        'O-',
                        'A+',
                        'A-',
                        'B+',
                        'B-',
                        'AB+',
                        'AB-',
                      ]
                          .map(
                            (v) => DropdownMenuItem<String>(
                              value: v,
                              child: Text(v),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _bloodType = v);
                      },
                    ),
                  ),
                ],
              ),
              if (_includeDependents) ...<Widget>[
                const SizedBox(height: 14),
                VabcCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Add First Child / Dependent (Optional)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _childNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Dependent Full Name',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _childRelationship,
                              decoration: const InputDecoration(
                                labelText: 'Relationship',
                              ),
                              items: const <String>[
                                'Child',
                                'Spouse',
                                'Parent',
                                'Sibling',
                                'Ward',
                              ]
                                  .map(
                                    (v) => DropdownMenuItem<String>(
                                      value: v,
                                      child: Text(v),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _childRelationship = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _childAgeCtrl,
                              keyboardType: TextInputType.number,
                              decoration:
                                  const InputDecoration(labelText: 'Age (yrs)'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving
                          ? null
                          : () => setState(() => _step = 0),
                      child: const Text('Back'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed:
                          _saving ? null : () => _submit(finishLater: false),
                      child: const Text('Save & Continue'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
