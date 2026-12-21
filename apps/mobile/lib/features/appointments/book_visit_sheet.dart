import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

/// Opens the guided 4-step cross-branch clinic visit booking wizard.
Future<void> showBookVisitSheet(
  BuildContext context,
  VabcAppState state, {
  ClinicBranch? initialBranch,
}) {
  return showVabcSheet<void>(
    context: context,
    backgroundColor: VabcColors.of(context).surface,
    builder: (sheetContext) => BookVisitSheet(
      state: state,
      initialBranch: initialBranch,
    ),
  );
}

class _DateOption {
  const _DateOption({
    required this.date,
    required this.dow,
    required this.day,
    required this.month,
    required this.label,
  });

  final DateTime date;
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
    this.initialBranch,
    super.key,
  });

  final VabcAppState state;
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

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static List<_DateOption> _buildRollingDates(DateTime anchor) {
    final start = DateTime(anchor.year, anchor.month, anchor.day);
    return List<_DateOption>.generate(30, (i) {
      final d = start.add(Duration(days: i));
      final dayStr = d.day.toString().padLeft(2, '0');
      final monthStr = _months[d.month - 1];
      final dowStr = i == 0 ? 'Today' : _weekdays[d.weekday - 1];
      return _DateOption(
        date: d,
        dow: dowStr,
        day: dayStr,
        month: monthStr,
        label: '$dowStr · $monthStr $dayStr',
      );
    }, growable: false);
  }

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _dependentCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  late final List<_DateOption> _dates;
  int _step = 0;
  late ClinicBranch _selectedBranch;
  late String _visitType;
  int _selectedDateIdx = 0;
  late String _selectedSlot;
  bool _forDependent = false;
  bool _showMonthGrid = false;
  bool _autoSchedulePepFollowUps = false;
  String _searchQuery = '';

  DateTime get _selectedDate => _dates[_selectedDateIdx].date;

  @override
  void initState() {
    super.initState();
    _dates = _buildRollingDates(DateTime.now());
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
    _visitType = _services[0].key;
    _ensureOpenSlotSelected();
    unawaited(_refreshSlotAvailability());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _dependentCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshSlotAvailability() async {
    await widget.state.loadBranchSlotAvailability(
      _selectedBranch,
      _selectedDate,
    );
    if (!mounted) return;
    setState(_ensureOpenSlotSelected);
  }

  void _ensureOpenSlotSelected() {
    final slots = widget.state.slotAvailabilityFor(
      _selectedBranch,
      _selectedDate,
    );
    if (slots.isEmpty) return;
    final currentOpen = slots.any(
      (slot) => slot.slotLabel == _selectedSlot && slot.isAvailable,
    );
    if (!currentOpen) {
      final firstOpen = slots.where((slot) => slot.isAvailable).firstOrNull;
      if (firstOpen != null) {
        _selectedSlot = firstOpen.slotLabel;
      }
    }
  }

  void _selectBranch(ClinicBranch branch) {
    if (!branch.isBookable) return;
    setState(() {
      _selectedBranch = branch;
      _ensureOpenSlotSelected();
    });
    unawaited(_refreshSlotAvailability());
  }

  void _selectDate(int index) {
    setState(() {
      _selectedDateIdx = index;
      _ensureOpenSlotSelected();
    });
    unawaited(_refreshSlotAvailability());
  }

  bool _hasPepDoseMarker(DateTime date) {
    for (final apt in widget.state.appointments) {
      final d = apt.scheduledDate;
      if (d != null &&
          apt.status == 'Booked' &&
          d.year == date.year &&
          d.month == date.month &&
          d.day == date.day) {
        return true;
      }
    }
    if (_visitType == 'Initial Bite Assessment') {
      final base = _selectedDate;
      for (final offset in const <int>[3, 7, 28]) {
        final target = base.add(Duration(days: offset));
        if (target.year == date.year &&
            target.month == date.month &&
            target.day == date.day) {
          return true;
        }
      }
    }
    return false;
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
    final dateOpt = _dates[_selectedDateIdx];
    final date = dateOpt.label;
    final slot = _selectedSlot;
    final depName = _forDependent ? _dependentCtrl.text.trim() : null;
    final note = _noteCtrl.text.trim();
    final autoPep =
        _visitType == 'Initial Bite Assessment' && _autoSchedulePepFollowUps;

    final booked = widget.state.bookAppointment(
      branch: branch,
      visitType: _visitType,
      dateLabel: date,
      timeSlot: slot,
      dependentName: depName,
      visitNote: note,
      scheduledDate: dateOpt.date,
      autoSchedulePepFollowUps: autoPep,
    );
    if (!booked) {
      setState(_ensureOpenSlotSelected);
      return;
    }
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
                    child: AnimatedBuilder(
                      animation: widget.state,
                      builder: (context, _) {
                        final canAdvance = _step != 2 ||
                            widget.state
                                .slotAvailabilityFor(
                                  _selectedBranch,
                                  _selectedDate,
                                )
                                .any((slot) => slot.isAvailable);
                        return TactileButton(
                          heavyHaptic: _step == 3,
                          child: ElevatedButton.icon(
                            onPressed: !canAdvance
                                ? null
                                : (_step < 3
                                    ? () => setState(() => _step += 1)
                                    : _submit),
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
                              _step < 3
                                  ? s.continueLabel
                                  : s.confirmAppointment,
                            ),
                          ),
                        );
                      },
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

    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final availability = widget.state.slotAvailabilityFor(
          _selectedBranch,
          _selectedDate,
        );
        final morningSlots =
            availability.where((slot) => slot.slotLabel.endsWith('AM')).toList();
        final afternoonSlots =
            availability.where((slot) => slot.slotLabel.endsWith('PM')).toList();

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
            Row(
              children: <Widget>[
                Expanded(child: VabcSectionHeader(title: s.preferredDate)),
                VabcSoftActionButton(
                  label: _showMonthGrid ? 'Strip' : 'Month',
                  icon: _showMonthGrid
                      ? CupertinoIcons.list_bullet
                      : CupertinoIcons.calendar,
                  tone: VabcActionTone.neutral,
                  onTap: () => setState(() => _showMonthGrid = !_showMonthGrid),
                ),
              ],
            ),
            if (_showMonthGrid)
              _buildMonthCalendarGrid(context, p, reduce)
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _dates.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final d = entry.value;
                    final selected = idx == _selectedDateIdx;
                    final hasPepDot = _hasPepDoseMarker(d.date);
                    return Padding(
                      padding: EdgeInsets.only(
                        right: idx < _dates.length - 1 ? 8 : 0,
                      ),
                      child: TactilePress(
                        onTap: () => _selectDate(idx),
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
                            color: selected
                                ? VabcColors.cerulean
                                : p.surfaceElevated,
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
                                  color:
                                      selected ? Colors.white : p.textSecondary,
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
                              if (hasPepDot) ...<Widget>[
                                const SizedBox(height: 3),
                                Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected
                                        ? Colors.white
                                        : VabcColors.mintInk,
                                  ),
                                ),
                              ],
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
                    .map((slot) => _buildSlotChip(context, slot, p, reduce))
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
                    .map((slot) => _buildSlotChip(context, slot, p, reduce))
                    .toList(growable: false),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildMonthCalendarGrid(
    BuildContext context,
    VabcPalette p,
    bool reduce,
  ) {
    final firstDate = _dates.first.date;
    final leadingBlanks = firstDate.weekday - 1;
    final totalCells = leadingBlanks + _dates.length;
    final rowCount = (totalCells / 7).ceil();

    return VabcCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: <Widget>[
          Row(
            children: _weekdays
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 6),
          for (var row = 0; row < rowCount; row++)
            Padding(
              padding: EdgeInsets.only(bottom: row < rowCount - 1 ? 4 : 0),
              child: Row(
                children: List<Widget>.generate(7, (col) {
                  final cellIdx = row * 7 + col;
                  final dateIdx = cellIdx - leadingBlanks;
                  if (dateIdx < 0 || dateIdx >= _dates.length) {
                    return const Expanded(child: SizedBox(height: 40));
                  }
                  final d = _dates[dateIdx];
                  final selected = dateIdx == _selectedDateIdx;
                  final hasPepDot = _hasPepDoseMarker(d.date);
                  return Expanded(
                    child: TactilePress(
                      onTap: () => _selectDate(dateIdx),
                      pressScale: 0.92,
                      semanticButton: true,
                      semanticLabel: d.label,
                      child: AnimatedContainer(
                        duration: reduce ? Duration.zero : VabcMotion.quick,
                        height: 40,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: selected
                              ? VabcColors.cerulean
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Text(
                              d.day,
                              style: TextStyle(
                                fontSize: 13,
                                fontFeatures: VabcTheme.tabular,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : p.heading,
                              ),
                            ),
                            if (hasPepDot)
                              Container(
                                margin: const EdgeInsets.only(top: 2),
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected
                                      ? Colors.white
                                      : VabcColors.mintInk,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSlotChip(
    BuildContext context,
    SlotAvailability slot,
    VabcPalette p,
    bool reduce,
  ) {
    final enabled = slot.isAvailable;
    final selected = enabled && _selectedSlot == slot.slotLabel;
    final bg = !enabled
        ? p.surfaceSubtle
        : selected
            ? p.ceruleanSoft
            : p.surface;
    final fg = !enabled
        ? p.textMuted
        : selected
            ? p.ceruleanText
            : p.textPrimary;
    final border = !enabled
        ? p.border.withValues(alpha: 0.45)
        : selected
            ? VabcColors.cerulean
            : p.border.withValues(alpha: 0.72);
    final badgeText = enabled ? '${slot.remainingSeats} left' : 'Full';
    final badgeColor = !enabled
        ? p.textMuted
        : selected
            ? p.ceruleanText
            : p.mintText;

    return Semantics(
      selected: selected,
      enabled: enabled,
      child: TactilePress(
        onTap: enabled
            ? () => setState(() => _selectedSlot = slot.slotLabel)
            : null,
        pressScale: 0.96,
        borderRadius: BorderRadius.circular(10),
        semanticLabel: '${slot.slotLabel} · $badgeText',
        semanticButton: true,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          curve: VabcMotion.easeOut,
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                slot.slotLabel,
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: -0.1,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                badgeText,
                style: TextStyle(
                  fontSize: 11,
                  fontFeatures: VabcTheme.tabular,
                  fontWeight: FontWeight.w700,
                  color: badgeColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepReview(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pricing = _selectedBranch.pricing;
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
        if (_visitType == 'Initial Bite Assessment') ...<Widget>[
          const SizedBox(height: 14),
          VabcCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                VabcTintedIconBox(
                  icon: CupertinoIcons.calendar_badge_plus,
                  size: 36,
                  radius: 9,
                  iconSize: 18,
                  backgroundColor: p.mintSoft,
                  iconColor: p.mintText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Auto-reserve PEP Follow-Ups (Days 3, 7, 28)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: p.heading,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Also reserve $_selectedSlot at ${_selectedBranch.code} for +3d, +7d, & +28d',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch.adaptive(
                  value: _autoSchedulePepFollowUps,
                  onChanged: (val) =>
                      setState(() => _autoSchedulePepFollowUps = val),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        AccentInfoStrip(
          accentColor: p.ceruleanText,
          backgroundColor: p.ceruleanSoft,
          child: Text(
            '${s.clinicPricingLabel}: PVRV ₱${pricing.pvrvDose} · ERIG ₱${pricing.erig200Iu} · Tetanus ₱${pricing.tetanusWash}',
            style: TextStyle(
              fontSize: 12.5,
              fontFeatures: VabcTheme.tabular,
              fontWeight: FontWeight.w600,
              color: p.heading,
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _noteCtrl,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: s.clinicNoteLabel,
            hintText: s.clinicNoteHint,
          ),
        ),
        if (_visitType == 'Initial Bite Assessment') ...<Widget>[
          const SizedBox(height: 14),
          VabcCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: <Widget>[
                VabcTintedIconBox(
                  icon: CupertinoIcons.calendar_badge_plus,
                  size: 36,
                  radius: 9,
                  iconSize: 18,
                  backgroundColor: p.mintSoft,
                  iconColor: p.mintText,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Auto-reserve PEP Follow-Ups (Days 3, 7, 28)',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: p.heading,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Also reserve $_selectedSlot at ${_selectedBranch.code} for +3d, +7d, & +28d',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Switch.adaptive(
                  value: _autoSchedulePepFollowUps,
                  onChanged: (val) =>
                      setState(() => _autoSchedulePepFollowUps = val),
                ),
              ],
            ),
          ),
        ],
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
