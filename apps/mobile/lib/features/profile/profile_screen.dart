import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/doh_category_badge.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../branches/victorio_near_me_sheet.dart';
import '../legal/privacy_policy_screen.dart';
import '../settings/settings_screen.dart';
import 'medical_qr_sheet.dart';

/// Opens the DOH Exposure Categories & Immediate First-Aid Guide sheet.
Future<void> showFirstAidGuideSheet(BuildContext context) {
  return showVabcSheet<void>(
    context: context,
    builder: (context) {
      final p = VabcColors.of(context);
      final s = VabcStrings.of(context);
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              VabcSheetChrome(
                title: s.dohGuideTitle,
                subtitle: s.firstAidSheetSubtitle,
              ),
              const SizedBox(height: 12),
              AccentInfoStrip(
                accentColor: p.mintText,
                backgroundColor: p.mintSoft,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      s.firstAidImmediateTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.mintText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.firstAidStepsBody,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: p.heading,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ...DohCategory.values.map(
                (cat) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VabcCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        DohCategoryBadge(category: cat),
                        const SizedBox(height: 8),
                        Text(
                          s.dohSummary(cat),
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Profile tab (Tab 4): grouped iOS clinical intake, allergies, Scannable QR & Settings.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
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

  void _saveMedicalInfo() {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.medicalSavedToast),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final patient = widget.state.patient;
    final medical = widget.state.medicalInfo;
    final hasAllergy = medical.allergiesDisplay != 'None known';

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
      children: <Widget>[
        VabcEntrance(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcSectionHeader(
                title: s.profileEyebrow,
                padding: const EdgeInsets.only(bottom: 4),
              ),
              Text(
                s.profileTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Identity & Scannable Medical Info QR Card
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: VabcColors.navy,
                      border: Border.all(color: VabcColors.mint, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      patient.fullName.isNotEmpty
                          ? patient.fullName.substring(0, 1).toUpperCase()
                          : 'P',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          patient.fullName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        Text(
                          patient.patientUid,
                          style: VabcTheme.monoIdStyleOf(context),
                        ),
                        Text(
                          '${s.homePrefix}: ${patient.homeBranchCode} · ${patient.homeBranchName}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AccentInfoStrip(
                accentColor: hasAllergy ? p.cat3Fg : p.mintText,
                backgroundColor: hasAllergy ? p.cat3Bg : p.mintSoft,
                child: Text(
                  '${s.weightLabel}: ${medical.weightKg.toStringAsFixed(1)} kg · ${s.bloodLabel}: ${medical.bloodType} · ${s.allergiesPrefix(medical.allergiesDisplay)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontFeatures: VabcTheme.tabular,
                    fontWeight: FontWeight.w700,
                    color: hasAllergy ? p.cat3Fg : p.mintText,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TactileButton(
                child: ElevatedButton.icon(
                  onPressed: () => showMedicalQrSheet(context, widget.state),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VabcColors.mint,
                    foregroundColor: VabcColors.navyDark,
                  ),
                  icon: const Icon(CupertinoIcons.qrcode, size: 19),
                  label: Text(s.showScannableMedicalQr),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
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
            ],
          ),
        ),
        const SizedBox(height: 20),
        VabcSectionHeader(title: s.emergencySaveHeader),
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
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
              const SizedBox(height: 14),
              TactileButton(
                heavyHaptic: true,
                child: ElevatedButton.icon(
                  onPressed: _saveMedicalInfo,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(s.saveMedicalInfo),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        VabcSectionHeader(title: s.clinicUtilitiesHeader),
        VabcCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _IosSettingsRow(
                icon: CupertinoIcons.gear_solid,
                iconBg: p.navySoft,
                iconColor: p.navyText,
                title: s.settingsTitle,
                subtitle: s.settingsSummary(widget.state.isDarkMode),
                onTap: () => openSettingsScreen(context, widget.state),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.location_fill,
                iconBg: p.ceruleanSoft,
                iconColor: p.ceruleanText,
                title: s.victorioNearMe,
                subtitle: s.activeBulacanClinics(
                  widget.state.activeBranches.length,
                ),
                onTap: () => openVictorioNearMe(
                  context,
                  widget.state,
                  allowBooking: true,
                ),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: Icons.medical_information_outlined,
                iconBg: p.mintSoft,
                iconColor: p.mintText,
                title: s.dohGuideTitle,
                subtitle: s.dohGuideSubtitle,
                onTap: () => showFirstAidGuideSheet(context),
              ),
              const Divider(indent: 58),
              _IosSettingsRow(
                icon: CupertinoIcons.slider_horizontal_3,
                iconBg: p.navySoft,
                iconColor: p.navyText,
                title: s.notifPrivacyTitle,
                subtitle: s.notifPrivacySubtitle,
                onTap: () => showNotificationPreferencesSheet(
                  context,
                  widget.state,
                ),
              ),
              const Divider(indent: 58),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: <Widget>[
                    VabcTintedIconBox(
                      icon: widget.state.isOfflineMode
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_done_rounded,
                      size: 32,
                      radius: 8,
                      iconSize: 17,
                      backgroundColor:
                          widget.state.isOfflineMode ? p.cat2Bg : p.mintSoft,
                      iconColor:
                          widget.state.isOfflineMode ? p.cat2Fg : p.mintText,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.offlineModeTitle,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            widget.state.isOfflineMode
                                ? s.offlineActiveSubtitle
                                : s.onlineSyncSubtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CupertinoSwitch(
                      value: widget.state.isOfflineMode,
                      activeTrackColor: VabcColors.cerulean,
                      inactiveTrackColor: p.surfaceSubtle,
                      onChanged: (_) => widget.state.toggleOfflineMode(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        TactileButton(
          child: OutlinedButton.icon(
            onPressed: widget.state.signOut,
            style: OutlinedButton.styleFrom(
              foregroundColor: p.cat3Fg,
            ),
            icon: const Icon(Icons.logout_rounded),
            label: Text(s.signOutPreview),
          ),
        ),
        const SizedBox(height: 14),
        // Cardless grey legal & account-deletion links at bottom of Profile tab
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 4,
          runSpacing: 0,
          children: <Widget>[
            TextButton(
              onPressed: () => showPrivacyPolicySheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.privacyPolicyLabel,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showTermsOfServiceSheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.termsOfService,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showAccessibilitySupportSheet(context),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.accessibilitySupport,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
            TextButton(
              onPressed: () => showDeleteAccountSheet(context, widget.state),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: p.textSecondary,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                s.deleteAccount,
                style:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          s.policyVersionFooter(widget.state.acceptedPolicyVersion ?? 'v2026.1'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            color: p.textMuted,
          ),
        ),
      ],
    );
  }
}

class _IosSettingsRow extends StatelessWidget {
  const _IosSettingsRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return TactilePress(
      onTap: onTap,
      pressScale: 0.985,
      semanticButton: true,
      semanticLabel: '$title, $subtitle',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            VabcTintedIconBox(
              icon: icon,
              size: 32,
              radius: 8,
              iconSize: 17,
              backgroundColor: iconBg,
              iconColor: iconColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 1),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              CupertinoIcons.chevron_forward,
              size: 16,
              color: p.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
