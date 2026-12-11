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

/// Camera-first Pre-Visit Wound Check with top Category II/III vs Category I switch.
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

  // Default to Mode 0 (Category II / III Camera View) when opening Wound Check.
  int _modeIndex = 0;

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
    _latestDraft = null;
    _scanSweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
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

  Future<void> _submitCat1Assessment() async {
    final s = VabcStrings.of(context);
    final created = widget.state.createMockTriage(
      category: DohCategory.cat1,
      biteSite: '$_selectedSite (Intact Skin)',
      animalType: '$_selectedAnimal ($_animalStatus)',
      exposureSummary: _localizedSummary(s),
    );
    setState(() => _latestDraft = created);
    if (!mounted) return;
    await showVabcSuccessSheet(
      context: context,
      title: s.cat1CalmTitle,
      subtitle: s.cat1CalmSub,
      detailLine: '${s.dohBadge(DohCategory.cat1)} · $_selectedSite',
      primaryLabel: s.attachAndBookVisit,
      onPrimary: () => _attachAndBook(created),
      icon: Icons.check_rounded,
      isMint: true,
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

  void _showScanDetailsSheet() {
    showVabcSheet<void>(
      context: context,
      backgroundColor: VabcColors.of(context).surface,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final p = VabcColors.of(sheetCtx);
          final s = VabcStrings.of(sheetCtx);

          void updateBoth(VoidCallback fn) {
            setState(fn);
            setSheetState(() {});
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  VabcSheetChrome(
                    title: s.scanDetailsSheetTitle,
                    subtitle: s.scanDetailsSheetSubtitle,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.animalAndBodySite,
                    style: Theme.of(sheetCtx).textTheme.titleMedium,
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
                            onTap: () => updateBoth(() => _selectedAnimal = a),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _biteSites
                        .map(
                          (site) => SelectableBox(
                            label: s.optionLabel(site),
                            selected: _selectedSite == site,
                            onTap: () => updateBoth(() => _selectedSite = site),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.demoCategoryToPreview,
                    style: Theme.of(sheetCtx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: CupertinoSlidingSegmentedControl<DohCategory>(
                      groupValue: _previewScenario,
                      backgroundColor: p.surfaceSubtle,
                      thumbColor: p.surfaceElevated,
                      children: <DohCategory, Widget>{
                        DohCategory.cat2: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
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
                          padding: const EdgeInsets.symmetric(vertical: 8),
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
                          updateBoth(() => _previewScenario = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  TactileButton(
                    heavyHaptic: true,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(sheetCtx).pop(),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      child: Text(s.doneLabel),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showHistorySheet() {
    showVabcSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final s = VabcStrings.of(sheetCtx);
        final records = widget.state.triageRecords;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetCtx).size.height * 0.72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
                  child: VabcSheetChrome(title: s.triageHistoryHeader),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: records
                        .map(
                          (rec) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _TriageHistoryTile(record: rec),
                          ),
                        )
                        .toList(growable: false),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pad = MediaQuery.paddingOf(context);
    final reduce = VabcMotion.reduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(18, pad.top + 14, 18, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Top Mode Switch: Category II / III (Camera First) vs Category I (No Photo)
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _modeIndex,
                  backgroundColor: p.surfaceSubtle,
                  thumbColor: p.surfaceElevated,
                  children: <int, Widget>{
                    0: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            CupertinoIcons.camera_fill,
                            size: 14,
                            color: p.heading,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.scannerCat23Tab,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.heading,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    1: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 9,
                        horizontal: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            CupertinoIcons.checkmark_shield,
                            size: 14,
                            color: p.heading,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.scannerCat1Tab,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: p.heading,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  },
                  onValueChanged: (val) {
                    if (val != null) {
                      ScaffoldMessenger.of(context).clearSnackBars();
                      setState(() => _modeIndex = val);
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                s.shortSafetyHint,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reduce ? Duration.zero : VabcMotion.quick,
            switchInCurve: VabcMotion.easeOut,
            child: ListView(
              key: ValueKey<int>(_modeIndex),
              padding: EdgeInsets.fromLTRB(18, 4, 18, pad.bottom + 82),
              children: <Widget>[
                if (_modeIndex == 0)
                  _buildCameraScannerView(context, reduce)
                else
                  _buildCat1View(context, reduce),
                const SizedBox(height: 12),
                _buildHistoryRow(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryRow(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return VabcCard(
      padding: EdgeInsets.zero,
      child: TactilePress(
        onTap: _showHistorySheet,
        pressScale: 0.985,
        semanticButton: true,
        semanticLabel: s.pastChecksBtn,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: <Widget>[
                VabcTintedIconBox(
                  icon: CupertinoIcons.clock,
                  size: 34,
                  radius: 10,
                  iconSize: 17,
                  backgroundColor: p.ceruleanSoft,
                  iconColor: p.ceruleanText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.pastChecksBtn,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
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
        ),
      ),
    );
  }

  Widget _buildCameraScannerView(BuildContext context, bool reduce) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final activeDraft = _latestDraft;
    final stackControls = MediaQuery.textScalerOf(context).scale(14) > 22;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // First visible element under the mode switch: Hero Camera Viewfinder
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 256),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[VabcColors.navyDark, Color(0xFF141827)],
              ),
              border: Border.all(
                color: VabcColors.mint.withValues(alpha: 0.28),
                width: 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                CustomPaint(
                  size: const Size(192, 136),
                  painter: _ReticlePainter(),
                ),
                AnimatedBuilder(
                  animation: _scanSweepCtrl,
                  builder: (context, _) {
                    if (!_scanSweepCtrl.isAnimating) {
                      return const SizedBox.shrink();
                    }
                    final y = -95 + (190 * _scanSweepCtrl.value);
                    return Transform.translate(
                      offset: Offset(0, y),
                      child: Container(
                        height: 3,
                        width: 204,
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
                              color: VabcColors.mint.withValues(alpha: 0.75),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 52, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: VabcColors.mint.withValues(alpha: 0.55),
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
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          letterSpacing: -0.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.viewfinderHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: VabcColors.mint.withValues(alpha: 0.92),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 6,
                    spacing: 6,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.42),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: InlineStatusLabel(
                          label: widget.state.isOfflineMode
                              ? s.edgeOfflineReady
                              : s.uiDemoMode,
                          color: VabcColors.mint,
                        ),
                      ),
                      TactilePress(
                        onTap: _showScanDetailsSheet,
                        pressScale: 0.95,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${s.optionLabel(_selectedAnimal)} · ${s.optionLabel(_selectedSite)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Native Camera Controls in Thumb Zone (Jakob's Law + Fitts's Law + Von Restorff)
        VabcCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: stackControls
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TactileButton(
                      heavyHaptic: true,
                      child: ElevatedButton.icon(
                        onPressed: () => _runMockTriage('Camera'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        icon: const Icon(CupertinoIcons.camera_fill, size: 19),
                        label: Text(s.cameraShutterLabel),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _runMockTriage('Gallery'),
                      icon: const Icon(CupertinoIcons.photo, size: 17),
                      label: Text(s.galleryShort),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _showScanDetailsSheet,
                      icon: const Icon(
                        CupertinoIcons.slider_horizontal_3,
                        size: 17,
                      ),
                      label: Text(
                        '${s.scanDetailsLabel} (${_previewScenario.shortCode})',
                      ),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: TactilePress(
                        onTap: () => _runMockTriage('Gallery'),
                        pressScale: 0.94,
                        semanticButton: true,
                        semanticLabel: s.pickPhoto,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: p.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.border.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                CupertinoIcons.photo,
                                size: 20,
                                color: p.heading,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                s.galleryShort,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.heading,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Dominant Von Restorff Circular Camera Shutter Button
                    TactilePress(
                      onTap: () => _runMockTriage('Camera'),
                      pressScale: 0.91,
                      heavyHaptic: true,
                      semanticButton: true,
                      semanticLabel: s.cameraShutterLabel,
                      child: Container(
                        width: 72,
                        height: 72,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: VabcColors.cerulean,
                            width: 2.5,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color:
                                  VabcColors.cerulean.withValues(alpha: 0.28),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                VabcColors.cerulean,
                                VabcColors.ceruleanHover,
                              ],
                            ),
                          ),
                          child: const Icon(
                            CupertinoIcons.camera_fill,
                            size: 28,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TactilePress(
                        onTap: _showScanDetailsSheet,
                        pressScale: 0.94,
                        semanticButton: true,
                        semanticLabel: s.scanDetailsLabel,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: p.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.border.withValues(alpha: 0.8),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                CupertinoIcons.slider_horizontal_3,
                                size: 20,
                                color: p.heading,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${s.scanDetailsLabel} · ${_previewScenario.shortCode}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.heading,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
                              const SizedBox(width: 8),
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
                            heavyHaptic: true,
                            child: ElevatedButton.icon(
                              onPressed: () => _attachAndBook(activeDraft),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 52),
                              ),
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
      ],
    );
  }

  Widget _buildCat1View(BuildContext context, bool reduce) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return VabcCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            s.scannerCat1Tab,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            s.cat1ModeSubtitle,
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
                      padding: const EdgeInsets.only(top: 14),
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
                          const SizedBox(height: 12),
                          TactileButton(
                            heavyHaptic: true,
                            child: ElevatedButton.icon(
                              onPressed: _submitCat1Assessment,
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 52),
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
                  : Padding(
                      key: const ValueKey<String>('cat1-switch-to-cam'),
                      padding: const EdgeInsets.only(top: 14),
                      child: OutlinedButton.icon(
                        onPressed: () => setState(() => _modeIndex = 0),
                        icon: const Icon(CupertinoIcons.camera_fill, size: 17),
                        label: Text(s.scannerCat23Tab),
                      ),
                    ),
            ),
          ),
        ],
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
              const SizedBox(width: 8),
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
