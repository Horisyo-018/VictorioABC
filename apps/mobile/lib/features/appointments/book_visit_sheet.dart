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

/// Opens the guided 4-step cross-branch clinic visit booking wizard.
Future<void> showBookVisitSheet(
  BuildContext context,
  VabcAppState state, {
  bool preferAttachPendingTriage = false,
  ClinicBranch? initialBranch,
}) {
  return showVabcSheet<void>(
    context: context,
    backgroundColor: VabcColors.of(context).surface,
    builder: (sheetContext) => BookVisitSheet(
      state: state,
      preferAttachPendingTriage: preferAttachPendingTriage,
      initialBranch: initialBranch,
    ),
  );
}

class _DateOption {
  const _DateOption({
    required this.dow,
    required this.day,
    required this.month,
    required this.label,
  });

  final String dow;
  final String day;
  final String month;
  final String label;
}

class _VisitServiceOption {
  const _VisitServiceOption({
    required this.key,
    required this.icon,
  });

  final String key;
  final IconData icon;
}

class BookVisitSheet extends StatefulWidget {
  const BookVisitSheet({
    required this.state,
    this.preferAttachPendingTriage = false,
    this.initialBranch,
    super.key,
  });

  final VabcAppState state;
  final bool preferAttachPendingTriage;
  final ClinicBranch? initialBranch;

  @override
  State<BookVisitSheet> createState() => _BookVisitSheetState();
}

class _BookVisitSheetState extends State<BookVisitSheet> {
  static const List<_VisitServiceOption> _services = <_VisitServiceOption>[
    _VisitServiceOption(
      key: 'Follow-Up PEP Dose',
      icon: Icons.vaccines_rounded,
    ),
    _VisitServiceOption(
      key: 'Initial Bite Assessment',
      icon: CupertinoIcons.bandage_fill,
    ),
    _VisitServiceOption(
      key: 'PrEP Vaccination',
      icon: CupertinoIcons.shield_lefthalf_fill,
    ),
    _VisitServiceOption(
      key: 'Anti-Tetanus / Booster',
      icon: CupertinoIcons.plus_circle_fill,
    ),
  ];

  static const List<_DateOption> _dates = <_DateOption>[
    _DateOption(dow: 'Today', day: '06', month: 'Dec', label: 'Today · Dec 06'),
    _DateOption(dow: 'Mon', day: '07', month: 'Dec', label: 'Mon · Dec 07'),
    _DateOption(dow: 'Tue', day: '08', month: 'Dec', label: 'Tue · Dec 08'),
    _DateOption(dow: 'Wed', day: '09', month: 'Dec', label: 'Wed · Dec 09'),
    _DateOption(dow: 'Thu', day: '10', month: 'Dec', label: 'Thu · Dec 10'),
    _DateOption(dow: 'Fri', day: '11', month: 'Dec', label: 'Fri · Dec 11'),
    _DateOption(dow: 'Sat', day: '12', month: 'Dec', label: 'Sat · Dec 12'),
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _dependentCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  int _step = 0;
  late ClinicBranch _selectedBranch;
  late String _visitType;
  int _selectedDateIdx = 0;
  late String _selectedSlot;
  late bool _attachTriage;
  bool _forDependent = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    final active = widget.state.activeBranches;
    final preferred = widget.initialBranch;
    if (preferred != null && preferred.isBookable) {
      _selectedBranch = preferred;
    } else {
      _selectedBranch = active.firstWhere(
        (b) => b.code == widget.state.patient.homeBranchCode,
        orElse: () => active.first,
      );
    }
    _selectedSlot = _selectedBranch.availableSlots.first;
    final hasPending = widget.state.latestPendingTriage != null;
    _visitType = (widget.preferAttachPendingTriage && hasPending)
        ? _services[1].key
        : _services[0].key;
    _attachTriage = widget.preferAttachPendingTriage && hasPending;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _dependentCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _selectBranch(ClinicBranch branch) {
    if (!branch.isBookable) return;
    setState(() {
      _selectedBranch = branch;
      if (branch.availableSlots.isNotEmpty &&
          !branch.availableSlots.contains(_selectedSlot)) {
        _selectedSlot = branch.availableSlots.first;
      }
    });
  }

  String _stepTitle(VabcStrings s) => switch (_step) {
        0 => s.bookingStepReason,
        1 => s.bookingStepClinic,
        2 => s.bookingStepSchedule,
        _ => s.bookingStepReview,
      };

  String _serviceSubtitle(VabcStrings s, String key) => switch (key) {
        'Follow-Up PEP Dose' => s.visitFollowUpSub,
        'Initial Bite Assessment' => s.visitInitialSub,
        'PrEP Vaccination' => s.visitPrepSub,
        'Anti-Tetanus / Booster' => s.visitTetanusSub,
        _ => '',
      };

  Future<void> _submit() async {
    final s = VabcStrings.of(context);
    final rootContext = Navigator.of(context).context;
    final branch = _selectedBranch;
    final date = _dates[_selectedDateIdx].label;
    final slot = _selectedSlot;
    final depName = _forDependent ? _dependentCtrl.text.trim() : null;
    final note = _noteCtrl.text.trim();

    widget.state.bookAppointment(
      branch: branch,
      visitType: _visitType,
      dateLabel: date,
      timeSlot: slot,
      attachPendingTriage: _attachTriage,
      dependentName: depName,
      visitNote: note,
    );
    Navigator.of(context).pop();
    if (!rootContext.mounted) return;
    await showVabcSuccessSheet(
      context: rootContext,
      title: s.bookingConfirmedTitle,
      subtitle: s.bookingConfirmedSub(
        branch.code,
        branch.displayName,
        date,
        slot,
      ),
      detailLine: s.visitTypeLabel(_visitType),
      primaryLabel: s.showQrNow,
      onPrimary: () => widget.state.setTab(1),
      icon: CupertinoIcons.calendar_today,
      isMint: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final reduce = VabcMotion.reduceMotion(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final sheetHeight = MediaQuery.of(context).size.height * 0.90;

    return SafeArea(
      child: SizedBox(
        height: sheetHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 12, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  VabcSheetChrome(
                    title: s.bookClinicVisit,
                    subtitle: '${s.bookingStepOfFour(_step + 1)} · ${_stepTitle(s)}',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: List<Widget>.generate(4, (i) {
                      final active = i <= _step;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i < 3 ? 6 : 0),
                          child: AnimatedContainer(
                            duration: reduce ? Duration.zero : VabcMotion.quick,
                            curve: VabcMotion.easeOut,
                            height: 4,
                            decoration: BoxDecoration(
                              color: active
                                  ? VabcColors.cerulean
                                  : p.surfaceSubtle,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border.withValues(alpha: 0.6)),
            Expanded(
              child: AnimatedSwitcher(
                duration: reduce ? Duration.zero : VabcMotion.quick,
                switchInCurve: VabcMotion.easeOut,
                child: ListView(
                  key: ValueKey<int>(_step),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 20),
                  children: <Widget>[
                    switch (_step) {
                      0 => _buildStepReason(context),
                      1 => _buildStepBranch(context),
                      2 => _buildStepSchedule(context),
                      _ => _buildStepReview(context),
                    },
                  ],
                ),
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(18, 10, 18, 12 + bottomInset),
              decoration: BoxDecoration(
                color: p.surface,
                border: Border(
                  top: BorderSide(
                    color: p.border.withValues(alpha: 0.65),
                    width: 0.6,
                  ),
                ),
              ),
              child: Row(
                children: <Widget>[
                  if (_step > 0) ...<Widget>[
                    OutlinedButton(
                      onPressed: () => setState(() => _step -= 1),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(84, 52),
                      ),
                      child: Text(s.back),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: TactileButton(
                      heavyHaptic: _step == 3,
                      child: ElevatedButton.icon(
                        onPressed: _step < 3
                            ? () => setState(() => _step += 1)
                            : _submit,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                        ),
                        icon: Icon(
                          _step < 3
                              ? CupertinoIcons.arrow_right
                              : CupertinoIcons.calendar_badge_plus,
                          size: 18,
                        ),
                        label: Text(
                          _step < 3 ? s.continueLabel : s.confirmAppointment,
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
    );
  }

  Widget _buildStepReason(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        VabcSectionHeader(title: s.visitType),
        ..._services.map((svc) {
          final selected = _visitType == svc.key;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TactilePress(
              onTap: () => setState(() => _visitType = svc.key),
              pressScale: 0.98,
              semanticButton: true,
              semanticLabel: s.visitTypeLabel(svc.key),
              child: AnimatedContainer(
                duration: VabcMotion.reduceMotion(context)
                    ? Duration.zero
                    : VabcMotion.quick,
                curve: VabcMotion.easeOut,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? p.ceruleanSoft : p.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selected
                        ? VabcColors.cerulean
                        : p.border.withValues(alpha: 0.72),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    VabcTintedIconBox(
                      icon: svc.icon,
                      size: 38,
                      radius: 10,
                      iconSize: 19,
                      backgroundColor: selected ? p.surface : p.navySoft,
                      iconColor: selected ? p.ceruleanText : p.navyText,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            s.visitTypeLabel(svc.key),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _serviceSubtitle(s, svc.key),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected
                          ? CupertinoIcons.check_mark_circled_solid
                          : CupertinoIcons.circle,
                      size: 20,
                      color: selected ? p.ceruleanText : p.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 10),
        VabcSectionHeader(title: s.visitingForHeader),
        SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<bool>(
            groupValue: _forDependent,
            backgroundColor: p.surfaceSubtle,
            thumbColor: p.surfaceElevated,
            children: <bool, Widget>{
              false: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Text(
                  s.forMyself,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.heading,
                  ),
                ),
              ),
              true: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Text(
                  s.forDependent,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.heading,
                  ),
                ),
              ),
            },
            onValueChanged: (val) {
              if (val != null) setState(() => _forDependent = val);
            },
          ),
        ),
        if (_forDependent) ...<Widget>[
          const SizedBox(height: 10),
          TextField(
            controller: _dependentCtrl,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: s.forDependent,
              hintText: s.dependentNameHint,
              prefixIcon: const Icon(CupertinoIcons.person_2, size: 18),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStepBranch(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final estimates = widget.state.branchesByDistance;
    final nearestCode = estimates.isNotEmpty ? estimates.first.branch.code : '';
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? estimates
        : estimates.where((e) {
            final b = e.branch;
            return b.name.toLowerCase().contains(q) ||
                b.area.toLowerCase().contains(q) ||
                b.municipality.toLowerCase().contains(q) ||
                b.address.toLowerCase().contains(q) ||
                b.code.toLowerCase().contains(q);
          }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: _searchCtrl,
          onChanged: (val) => setState(() => _searchQuery = val),
          decoration: InputDecoration(
            hintText: s.searchBranchHint,
            prefixIcon: const Icon(CupertinoIcons.search, size: 18),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    tooltip: s.closeTooltip,
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(CupertinoIcons.xmark_circle_fill, size: 18),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          VabcCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  s.noBranchesMatch,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                  child: Text(s.closeTooltip),
                ),
              ],
            ),
          )
        else
          ...filtered.map((est) {
            final branch = est.branch;
            final isHome = branch.code == widget.state.patient.homeBranchCode;
            final isNearest = branch.code == nearestCode;
            return _BranchPickerCard(
              branch: branch,
              distanceKm: est.distanceKm,
              travelMinutes: est.travelMinutes,
              badgeText: isHome
                  ? s.homePrefix
                  : (isNearest ? s.nearestOpen : null),
              badgeColor: isHome ? p.ceruleanText : p.mintText,
              isSelected: branch.code == _selectedBranch.code,
              onTap: () => _selectBranch(branch),
            );
          }),
      ],
    );
  }

  Widget _buildStepSchedule(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final reduce = VabcMotion.reduceMotion(context);
    final slots = _selectedBranch.availableSlots;
    final morningSlots = slots.where((t) => t.endsWith('AM')).toList();
    final afternoonSlots = slots.where((t) => t.endsWith('PM')).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        VabcCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: CupertinoIcons.location_fill,
                size: 34,
                radius: 9,
                iconSize: 16,
                backgroundColor: p.ceruleanSoft,
                iconColor: p.ceruleanText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${_selectedBranch.code} · ${_selectedBranch.displayName}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      _selectedBranch.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              VabcSoftActionButton(
                label: s.changeBtn,
                tone: VabcActionTone.neutral,
                onTap: () => setState(() => _step = 1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        VabcSectionHeader(title: s.preferredDate),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _dates.asMap().entries.map((entry) {
              final idx = entry.key;
              final d = entry.value;
              final selected = idx == _selectedDateIdx;
              return Padding(
                padding: EdgeInsets.only(right: idx < _dates.length - 1 ? 8 : 0),
                child: TactilePress(
                  onTap: () => setState(() => _selectedDateIdx = idx),
                  pressScale: 0.94,
                  semanticButton: true,
                  semanticLabel: d.label,
                  child: AnimatedContainer(
                    duration: reduce ? Duration.zero : VabcMotion.quick,
                    curve: VabcMotion.easeOut,
                    constraints: const BoxConstraints(
                      minWidth: 68,
                      minHeight: 74,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? VabcColors.cerulean : p.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? VabcColors.cerulean
                            : p.border.withValues(alpha: 0.8),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          d.dow,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : p.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.day,
                          style: TextStyle(
                            fontSize: 18,
                            fontFeatures: VabcTheme.tabular,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : p.heading,
                          ),
                        ),
                        Text(
                          d.month,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: selected
                                ? Colors.white.withValues(alpha: 0.9)
                                : p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          s.availableTimeSlots(_selectedBranch.code),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (morningSlots.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Icon(CupertinoIcons.sun_max, size: 15, color: p.textSecondary),
              const SizedBox(width: 6),
              Text(
                s.morningSlots,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: morningSlots
                .map(
                  (slot) => SelectableBox(
                    label: slot,
                    selected: _selectedSlot == slot,
                    onTap: () => setState(() => _selectedSlot = slot),
                  ),
                )
                .toList(growable: false),
          ),
        ],
        if (afternoonSlots.isNotEmpty) ...<Widget>[
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Icon(CupertinoIcons.sunset, size: 15, color: p.textSecondary),
              const SizedBox(width: 6),
              Text(
                s.afternoonSlots,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: afternoonSlots
                .map(
                  (slot) => SelectableBox(
                    label: slot,
                    selected: _selectedSlot == slot,
                    onTap: () => setState(() => _selectedSlot = slot),
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ],
    );
  }

  Widget _buildStepReview(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pendingTriage = widget.state.latestPendingTriage;
    final depName = _dependentCtrl.text.trim();
    final patientLabel = _forDependent && depName.isNotEmpty
        ? depName
        : widget.state.patient.fullName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        VabcCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: <Widget>[
              _ReviewRow(
                icon: Icons.vaccines_rounded,
                title: s.visitType,
                value: s.visitTypeLabel(_visitType),
                subtitle: patientLabel,
                actionLabel: s.editInfo,
                onAction: () => setState(() => _step = 0),
              ),
              const Divider(indent: 52),
              _ReviewRow(
                icon: CupertinoIcons.location_fill,
                title: s.selectBranch,
                value: '${_selectedBranch.code} · ${_selectedBranch.displayName}',
                subtitle:
                    '${_selectedBranch.address} · ${_selectedBranch.contactNo}',
                actionLabel: s.editInfo,
                onAction: () => setState(() => _step = 1),
              ),
              const Divider(indent: 52),
              _ReviewRow(
                icon: CupertinoIcons.calendar_today,
                title: s.preferredDate,
                value: '${_dates[_selectedDateIdx].label} · $_selectedSlot',
                subtitle: _selectedBranch.hours,
                actionLabel: s.editInfo,
                onAction: () => setState(() => _step = 2),
              ),
            ],
          ),
        ),
        if (pendingTriage != null) ...<Widget>[
          const SizedBox(height: 14),
          DashedBorderBox(
            backgroundColor: p.navySoft,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        s.attachPreliminaryTriage,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    CupertinoSwitch(
                      value: _attachTriage,
                      activeTrackColor: VabcColors.cerulean,
                      inactiveTrackColor: p.surfaceSubtle,
                      onChanged: (v) => setState(() => _attachTriage = v),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                DohCategoryBadge(
                  category: pendingTriage.aiCategory,
                  compact: true,
                ),
                const SizedBox(height: 4),
                Text(
                  '${pendingTriage.biteSite} · ${pendingTriage.animalType} (${s.awaitingClinicianCheck})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          controller: _noteCtrl,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: s.clinicNoteLabel,
            hintText: s.clinicNoteHint,
          ),
        ),
        const SizedBox(height: 14),
        AccentInfoStrip(
          accentColor: p.mintText,
          backgroundColor: p.mintSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                s.whatToBringTitle,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: p.mintText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                s.whatToBringBody,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: p.heading,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BranchPickerCard extends StatelessWidget {
  const _BranchPickerCard({
    required this.branch,
    required this.distanceKm,
    required this.travelMinutes,
    required this.badgeText,
    required this.badgeColor,
    required this.isSelected,
    required this.onTap,
  });

  final ClinicBranch branch;
  final double distanceKm;
  final int travelMinutes;
  final String? badgeText;
  final Color badgeColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final enabled = branch.isBookable;
    final reduce = VabcMotion.reduceMotion(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TactilePress(
        onTap: enabled ? onTap : null,
        pressScale: 0.98,
        semanticButton: true,
        semanticLabel: '${branch.code} · ${branch.displayName}',
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          curve: VabcMotion.easeOut,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: !enabled
                ? p.surfaceSubtle
                : isSelected
                    ? p.ceruleanSoft
                    : p.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected
                  ? VabcColors.cerulean
                  : p.border.withValues(alpha: 0.72),
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                isSelected
                    ? CupertinoIcons.check_mark_circled_solid
                    : CupertinoIcons.circle,
                size: 20,
                color: isSelected ? p.ceruleanText : p.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${branch.code} · ${branch.displayName}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: enabled ? p.heading : p.textMuted,
                            ),
                          ),
                        ),
                        if (badgeText != null) ...<Widget>[
                          const SizedBox(width: 6),
                          InlineStatusLabel(
                            label: badgeText ?? '',
                            color: badgeColor,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${distanceKm.toStringAsFixed(1)} km · ~$travelMinutes min · ${branch.hours}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: p.ceruleanText,
                            fontFeatures: VabcTheme.tabular,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      branch.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 18, color: p.ceruleanText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          VabcSoftActionButton(
            label: actionLabel,
            tone: VabcActionTone.neutral,
            onTap: onAction,
          ),
        ],
      ),
    );
  }
}
