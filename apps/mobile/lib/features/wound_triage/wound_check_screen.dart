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
import '../../core/widgets/permission_rationale.dart';
import '../../core/widgets/vabc_card.dart';
import '../appointments/book_visit_sheet.dart';

/// Center-Tab AI Wound Check & Category I Patient Screening Questionnaire (Tab 2).
class WoundCheckScreen extends StatefulWidget {
  const WoundCheckScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<WoundCheckScreen> createState() => _WoundCheckScreenState();
}

class _WoundCheckScreenState extends State<WoundCheckScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _contactTypes = <String>[
    'Touched / Fed Animal',
    'Licked Intact Skin',
    'Licked Broken Skin',
    'Scratch / Bite',
  ];
  static const List<String> _skinConditions = <String>[
    'Intact Skin (No Break)',
    'Minor Scratch (No Bleeding)',
    'Bleeding / Deep Bite',
  ];
  static const List<String> _animalStatuses = <String>[
    'Vaccinated Pet',
    'Unvaccinated Pet',
    'Stray / Unknown',
  ];
  static const List<String> _animals = <String>['Dog', 'Cat', 'Other'];
  static const List<String> _biteSites = <String>[
    'Hand / Finger',
    'Leg / Calf',
    'Arm',
    'Face / Neck',
  ];

  String _contactType = _contactTypes[0];
  String _skinCondition = _skinConditions[0];
  String _animalStatus = _animalStatuses[0];
  bool _washedWithSoap15Min = true;

  String _selectedAnimal = _animals[0];
  String _selectedSite = _biteSites[1];
  DohCategory _previewScenario = DohCategory.cat2;
  WoundTriageRecord? _latestDraft;

  late final AnimationController _scanSweepCtrl;

  @override
  void initState() {
    super.initState();
    _latestDraft = widget.state.latestPendingTriage;
    _scanSweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
  }

  @override
  void dispose() {
    _scanSweepCtrl.dispose();
    super.dispose();
  }

  bool get _isLikelyCat1 {
    final intactContact = _contactType == _contactTypes[0] ||
        _contactType == _contactTypes[1];
    return intactContact && _skinCondition == _skinConditions[0];
  }

  String _localizedSummary(VabcStrings s) {
    final washText = _washedWithSoap15Min ? s.qWashed15Min : s.notNow;
    return '${s.optionLabel(_contactType)} · ${s.optionLabel(_skinCondition)} · ${s.optionLabel(_animalStatus)} · $washText';
  }

  void _submitCat1Assessment() {
    final s = VabcStrings.of(context);
    final p = VabcColors.of(context);
    final created = widget.state.createMockTriage(
      category: DohCategory.cat1,
      biteSite: '$_selectedSite (Intact Skin)',
      animalType: '$_selectedAnimal ($_animalStatus)',
      exposureSummary: _localizedSummary(s),
    );
    setState(() => _latestDraft = created);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(s.cat1LoggedToast),
      ),
    );
  }

  Future<void> _runMockTriage(String sourceLabel) async {
    final s = VabcStrings.of(context);
    final p = VabcColors.of(context);
    final permission = sourceLabel == 'Camera'
        ? DemoPermission.camera
        : DemoPermission.photos;
    final allowed = await ensureDemoPermission(
      context,
      widget.state,
      permission,
    );
    if (!mounted || !allowed) return;

    if (!VabcMotion.reduceMotion(context)) {
      _scanSweepCtrl.forward(from: 0);
    }
    final created = widget.state.createMockTriage(
      category: _previewScenario,
      biteSite: _selectedSite,
      animalType: '$_selectedAnimal ($_animalStatus)',
      exposureSummary: _localizedSummary(s),
    );
    setState(() => _latestDraft = created);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(
          s.previewReadyToast(sourceLabel, created.aiCategory.shortCode),
        ),
      ),
    );
  }

  void _attachAndBook(WoundTriageRecord record) {
    widget.state.attachTriageToQr(record.id);
    setState(() => _latestDraft = widget.state.attachedPendingTriage);
    showBookVisitSheet(
      context,
      widget.state,
      preferAttachPendingTriage: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final reduce = VabcMotion.reduceMotion(context);
    final activeDraft = _latestDraft ?? widget.state.latestPendingTriage;
    final stackButtons = MediaQuery.textScalerOf(context).scale(14) > 20;

    return ListView(
      padding: EdgeInsets.fromLTRB(18, pad.top + 16, 18, pad.bottom + 80),
      children: <Widget>[
        VabcEntrance(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcSectionHeader(
                title: s.triageEyebrow,
                padding: const EdgeInsets.only(bottom: 4),
              ),
              Text(
                s.triageTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                s.triageSubtitle,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AccentInfoStrip(
          accentColor: p.navyText,
          backgroundColor: p.navySoft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.verified_user_outlined,
                color: p.navyText,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.clinicalSafetyNotice,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: p.navyText,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Step 1: Exposure & Category I Questions
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const _StepBadge(step: '01'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.step1Title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                s.step1Subtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Text(
                s.qContactType,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _contactTypes
                    .map(
                      (c) => SelectableBox(
                        label: s.optionLabel(c),
                        selected: _contactType == c,
                        onTap: () => setState(() => _contactType = c),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                s.qSkinBroken,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _skinConditions
                    .map(
                      (item) => SelectableBox(
                        label: s.optionLabel(item),
                        selected: _skinCondition == item,
                        onTap: () => setState(() => _skinCondition = item),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                s.qAnimalStatus,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _animalStatuses
                    .map(
                      (st) => SelectableBox(
                        label: s.optionLabel(st),
                        selected: _animalStatus == st,
                        onTap: () => setState(() => _animalStatus = st),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(
                        () => _washedWithSoap15Min = !_washedWithSoap15Min,
                      ),
                      child: Text(
                        s.qWashed15Min,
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
                    value: _washedWithSoap15Min,
                    activeTrackColor: VabcColors.cerulean,
                    inactiveTrackColor: p.surfaceSubtle,
                    onChanged: (v) => setState(() => _washedWithSoap15Min = v),
                  ),
                ],
              ),
              VabcAnimatedSize(
                child: AnimatedSwitcher(
                  duration: reduce ? Duration.zero : VabcMotion.quick,
                  child: _isLikelyCat1
                      ? Padding(
                          key: const ValueKey<String>('cat1-submit'),
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              AccentInfoStrip(
                                accentColor: p.mintText,
                                backgroundColor: p.mintSoft,
                                child: Text(
                                  s.cat1Hint,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.mintText,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              TactileButton(
                                child: ElevatedButton.icon(
                                  onPressed: _submitCat1Assessment,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: VabcColors.mint,
                                    foregroundColor: VabcColors.navyDark,
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                  ),
                                  label: Text(s.submitCat1Btn),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(
                          key: ValueKey<String>('cat1-hidden'),
                        ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Step 2: Camera Viewfinder Wound Scanner Mock
        VabcCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const _StepBadge(step: '02'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.step2Title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 188,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[VabcColors.navyDark, Color(0xFF1A1D30)],
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: <Widget>[
                      CustomPaint(
                        size: const Size(164, 118),
                        painter: _ReticlePainter(),
                      ),
                      AnimatedBuilder(
                        animation: _scanSweepCtrl,
                        builder: (context, _) {
                          if (!_scanSweepCtrl.isAnimating) {
                            return const SizedBox.shrink();
                          }
                          final y = -70 + (140 * _scanSweepCtrl.value);
                          return Transform.translate(
                            offset: Offset(0, y),
                            child: Container(
                              height: 3,
                              width: 170,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: <Color>[
                                    VabcColors.mint.withValues(alpha: 0),
                                    VabcColors.mint,
                                    VabcColors.mint.withValues(alpha: 0),
                                  ],
                                ),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color:
                                        VabcColors.mint.withValues(alpha: 0.7),
                                    blurRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: VabcColors.mint.withValues(alpha: 0.5),
                              ),
                            ),
                            child: const Icon(
                              Icons.center_focus_strong_rounded,
                              size: 26,
                              color: VabcColors.mint,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.viewfinderTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              letterSpacing: -0.15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.viewfinderHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: VabcColors.mint.withValues(alpha: 0.92),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.36),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: InlineStatusLabel(
                            label: widget.state.isOfflineMode
                                ? s.edgeOfflineReady
                                : s.uiDemoMode,
                            color: VabcColors.mint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.animalAndBodySite,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _animals
                    .map(
                      (a) => SelectableBox(
                        label: s.optionLabel(a),
                        selected: _selectedAnimal == a,
                        onTap: () => setState(() => _selectedAnimal = a),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _biteSites
                    .map(
                      (site) => SelectableBox(
                        label: s.optionLabel(site),
                        selected: _selectedSite == site,
                        onTap: () => setState(() => _selectedSite = site),
                      ),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Text(
                s.demoCategoryToPreview,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<DohCategory>(
                  groupValue: _previewScenario,
                  backgroundColor: p.surfaceSubtle,
                  thumbColor: p.surfaceElevated,
                  children: <DohCategory, Widget>{
                    DohCategory.cat1: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        'Cat I',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.heading,
                        ),
                      ),
                    ),
                    DohCategory.cat2: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        'Cat II',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.heading,
                        ),
                      ),
                    ),
                    DohCategory.cat3: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Text(
                        'Cat III',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.heading,
                        ),
                      ),
                    ),
                  },
                  onValueChanged: (value) {
                    if (value != null) {
                      setState(() => _previewScenario = value);
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (stackButtons)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TactileButton(
                      heavyHaptic: true,
                      child: ElevatedButton.icon(
                        onPressed: () => _runMockTriage('Camera'),
                        icon: const Icon(CupertinoIcons.camera_fill, size: 17),
                        label: Text(s.captureAndPreview),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TactileButton(
                      child: OutlinedButton.icon(
                        onPressed: () => _runMockTriage('Gallery'),
                        icon: const Icon(CupertinoIcons.photo, size: 17),
                        label: Text(s.pickPhoto),
                      ),
                    ),
                  ],
                )
              else
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TactileButton(
                        heavyHaptic: true,
                        child: ElevatedButton.icon(
                          onPressed: () => _runMockTriage('Camera'),
                          icon: const Icon(
                            CupertinoIcons.camera_fill,
                            size: 17,
                          ),
                          label: Text(s.captureAndPreview),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TactileButton(
                        child: OutlinedButton.icon(
                          onPressed: () => _runMockTriage('Gallery'),
                          icon: const Icon(CupertinoIcons.photo, size: 17),
                          label: Text(s.pickPhoto),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        VabcAnimatedSize(
          child: AnimatedSwitcher(
            duration: reduce ? Duration.zero : VabcMotion.standard,
            transitionBuilder: (child, animation) {
              if (reduce) return child;
              final curved = CurvedAnimation(
                parent: animation,
                curve: VabcMotion.easeOut,
              );
              return FadeTransition(
                opacity: curved,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
                  child: child,
                ),
              );
            },
            child: activeDraft != null
                ? Padding(
                    key: ValueKey<String>(activeDraft.id),
                    padding: const EdgeInsets.only(top: 16),
                    child: DashedBorderBox(
                      backgroundColor: p.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  s.preliminaryAiSuggestion,
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              InlineStatusLabel(
                                label: s.triageStatus(activeDraft.status),
                                color: p.navyText,
                                icon: Icons.hourglass_top_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DohCategoryBadge(category: activeDraft.aiCategory),
                          const SizedBox(height: 8),
                          Text(
                            s.previewMeta(
                              s.dohUrgency(activeDraft.aiCategory),
                              activeDraft.confidencePercent,
                              activeDraft.executionMode,
                            ),
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: p.heading,
                                  fontFeatures: VabcTheme.tabular,
                                ),
                          ),
                          if (activeDraft.exposureSummary != null) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              s.intakeAnswersPrefix(
                                activeDraft.exposureSummary ?? '',
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            s.dohSummary(activeDraft.aiCategory),
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(fontSize: 13.5),
                          ),
                          const SizedBox(height: 12),
                          AccentInfoStrip(
                            accentColor: p.mintText,
                            backgroundColor: p.mintSoft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  Icons.clean_hands_outlined,
                                  size: 18,
                                  color: p.mintText,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.immediateFirstAidStrip,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: p.mintText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          TactileButton(
                            child: ElevatedButton.icon(
                              onPressed: () => _attachAndBook(activeDraft),
                              icon: const Icon(CupertinoIcons.qrcode, size: 19),
                              label: Text(
                                activeDraft.attachedToQr
                                    ? s.attachedBookVisit
                                    : s.attachAndBookVisit,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 22),
        VabcSectionHeader(title: s.triageHistoryHeader),
        ...widget.state.triageRecords.map(
          (rec) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TriageHistoryTile(record: rec),
          ),
        ),
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.step});

  final String step;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: VabcColors.navy,
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: Text(
        step,
        style: const TextStyle(
          color: VabcColors.mint,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          fontFeatures: VabcTheme.tabular,
        ),
      ),
    );
  }
}

class _TriageHistoryTile extends StatelessWidget {
  const _TriageHistoryTile({required this.record});

  final WoundTriageRecord record;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final statusColor = switch (record.status) {
      TriageVerificationStatus.providerVerified => p.mintText,
      TriageVerificationStatus.overriddenByProvider => p.ceruleanText,
      TriageVerificationStatus.pendingVerification => p.navyText,
    };

    return VabcCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${record.biteSite} · ${record.animalType}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              InlineStatusLabel(
                label: s.triageStatus(record.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 8),
          DohCategoryBadge(category: record.aiCategory, compact: true),
          if (record.exposureSummary != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              s.screeningPrefix(record.exposureSummary ?? ''),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 6),
          Text(
            record.verifiedCategory != null
                ? s.verifiedMeta(
                    record.createdLabel,
                    record.verifiedCategory?.shortCode ?? '',
                    record.verifiedBy ?? 'Clinician',
                  )
                : s.unverifiedMeta(
                    record.createdLabel,
                    record.confidencePercent,
                    record.executionMode,
                  ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ReticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bracket = Paint()
      ..color = VabcColors.mint
      ..strokeWidth = 2.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final crosshair = Paint()
      ..color = VabcColors.mint.withValues(alpha: 0.25)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(size.width / 2 - 12, size.height / 2),
      Offset(size.width / 2 + 12, size.height / 2),
      crosshair,
    );
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2 - 12),
      Offset(size.width / 2, size.height / 2 + 12),
      crosshair,
    );

    const len = 18.0;
    final w = size.width;
    final h = size.height;

    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      bracket,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w, 0)
        ..lineTo(w, len),
      bracket,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h)
        ..lineTo(len, h),
      bracket,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w, h)
        ..lineTo(w, h - len),
      bracket,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
