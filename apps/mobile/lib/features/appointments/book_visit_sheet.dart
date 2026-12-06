import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/doh_category_badge.dart';
import '../../core/widgets/ios_motion.dart';

/// Opens the cross-branch clinic visit booking sheet.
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
  static const List<String> _visitTypes = <String>[
    'Follow-Up PEP Dose',
    'Initial Bite Assessment',
  ];

  static const List<String> _dates = <String>[
    'Today · Dec 06',
    'Tomorrow · Dec 07',
    'Mon · Dec 08',
    'Wed · Dec 10',
  ];

  late ClinicBranch _selectedBranch;
  late String _visitType;
  String _selectedDate = _dates.first;
  late String _selectedSlot;
  late bool _attachTriage;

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
        ? _visitTypes[1]
        : _visitTypes[0];
    _attachTriage = widget.preferAttachPendingTriage && hasPending;
  }

  void _selectBranch(ClinicBranch branch) {
    if (!branch.isBookable) return;
    setState(() {
      _selectedBranch = branch;
      if (branch.availableSlots.isNotEmpty) {
        _selectedSlot = branch.availableSlots.first;
      }
    });
  }

  void _submit() {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    widget.state.bookAppointment(
      branch: _selectedBranch,
      visitType: _visitType,
      dateLabel: _selectedDate,
      timeSlot: _selectedSlot,
      attachPendingTriage: _attachTriage,
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: p.snackBarBg,
        content: Text(
          s.visitBookedToast(
            _selectedBranch.code,
            _selectedBranch.name,
            _selectedDate,
            _selectedSlot,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final pendingTriage = widget.state.latestPendingTriage;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 22 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            VabcSheetChrome(
              title: s.bookClinicVisit,
              subtitle: s.bookVisitSubtitle,
            ),
            const SizedBox(height: 16),
            VabcSectionHeader(title: s.selectBranch),
            ...widget.state.branches.map(
              (branch) => _BranchSelectTile(
                branch: branch,
                isSelected: branch.code == _selectedBranch.code,
                onTap: () => _selectBranch(branch),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.visitType,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _visitTypes
                  .map(
                    (type) => SelectableBox(
                      label: s.visitTypeLabel(type),
                      selected: _visitType == type,
                      onTap: () => setState(() => _visitType = type),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 14),
            Text(
              s.preferredDate,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _dates
                  .map(
                    (date) => SelectableBox(
                      label: date,
                      selected: _selectedDate == date,
                      onTap: () => setState(() => _selectedDate = date),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: 14),
            Text(
              s.availableTimeSlots(_selectedBranch.code),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _selectedBranch.availableSlots
                  .map(
                    (slot) => SelectableBox(
                      label: slot,
                      selected: _selectedSlot == slot,
                      onTap: () => setState(() => _selectedSlot = slot),
                    ),
                  )
                  .toList(growable: false),
            ),
            if (pendingTriage != null) ...<Widget>[
              const SizedBox(height: 16),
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
            const SizedBox(height: 20),
            TactileButton(
              heavyHaptic: true,
              child: ElevatedButton.icon(
                onPressed: _submit,
                icon: const Icon(CupertinoIcons.calendar_badge_plus),
                label: Text(s.confirmAppointment),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BranchSelectTile extends StatelessWidget {
  const _BranchSelectTile({
    required this.branch,
    required this.isSelected,
    required this.onTap,
  });

  final ClinicBranch branch;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final enabled = branch.isBookable;
    final reduce = VabcMotion.reduceMotion(context);
    final statusColor = branch.isBookable ? p.mintText : p.cat2Fg;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TactilePress(
        onTap: enabled ? onTap : null,
        pressScale: 0.975,
        child: AnimatedContainer(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          curve: VabcMotion.easeOut,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: !enabled
                ? p.surfaceSubtle
                : isSelected
                    ? p.ceruleanSoft
                    : p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? VabcColors.cerulean
                  : p.border.withValues(alpha: 0.85),
              width: isSelected ? 1.5 : 0.8,
            ),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                !enabled
                    ? Icons.block_rounded
                    : isSelected
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                size: 20,
                color: !enabled
                    ? p.textMuted
                    : isSelected
                        ? p.ceruleanText
                        : p.textSecondary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${branch.code} · ${branch.name}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: enabled ? p.heading : p.textMuted,
                      ),
                    ),
                    Text(
                      branch.hours,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              InlineStatusLabel(
                label: s.branchStatus(branch.status),
                color: statusColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
