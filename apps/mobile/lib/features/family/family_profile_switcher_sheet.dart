import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';

Future<void> showFamilyProfileSwitcherSheet(
  BuildContext context,
  VabcAppState state,
) {
  return showVabcSheet<void>(
    context: context,
    backgroundColor: VabcColors.of(context).surface,
    builder: (_) => FamilyProfileSwitcherSheet(state: state),
  );
}

class FamilyProfileSwitcherSheet extends StatefulWidget {
  const FamilyProfileSwitcherSheet({required this.state, super.key});

  final VabcAppState state;

  @override
  State<FamilyProfileSwitcherSheet> createState() =>
      _FamilyProfileSwitcherSheetState();
}

class _FamilyProfileSwitcherSheetState
    extends State<FamilyProfileSwitcherSheet> {
  bool _showForm = false;
  String? _editingId;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _relationship = 'Child';
  String _sex = 'Male';

  static const List<String> _avatarPalette = <String>[
    '#0284C7',
    '#0D9488',
    '#7C3AED',
    '#D97706',
    '#DC2626',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  void _openAddForm() {
    setState(() {
      _showForm = true;
      _editingId = null;
      _error = null;
      _nameCtrl.clear();
      _ageCtrl.text = '7';
      _weightCtrl.text = '24';
      _relationship = 'Child';
      _sex = 'Male';
    });
  }

  void _openEditForm(FamilyDependent dep) {
    setState(() {
      _showForm = true;
      _editingId = dep.id;
      _error = null;
      _nameCtrl.text = dep.fullName;
      _ageCtrl.text = dep.ageYears.toString();
      _weightCtrl.text =
          dep.weightKg > 0 ? dep.weightKg.toStringAsFixed(1) : '24';
      _relationship = dep.relationship;
      _sex = dep.sex.isNotEmpty ? dep.sex : 'Male';
    });
  }

  Future<void> _saveForm() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please enter the dependent full name.');
      return;
    }
    final age = int.tryParse(_ageCtrl.text.trim()) ?? 0;
    final weight = double.tryParse(_weightCtrl.text.trim()) ?? 0.0;
    final color =
        _avatarPalette[widget.state.dependents.length % _avatarPalette.length];

    if (_editingId != null) {
      final existing = widget.state.dependents
          .firstWhere((d) => d.id == _editingId);
      await widget.state.updateDependent(
        existing.copyWith(
          fullName: name,
          relationship: _relationship,
          ageYears: age,
          sex: _sex,
          weightKg: weight,
        ),
      );
    } else {
      final ok = await widget.state.addDependent(
        FamilyDependent(
          id: '',
          dependentUid: '',
          fullName: name,
          relationship: _relationship,
          ageYears: age,
          sex: _sex,
          weightKg: weight,
          avatarColor: color,
        ),
      );
      if (!ok) {
        setState(
          () => _error =
              'Maximum of ${VabcAppState.maxDependents} dependents allowed.',
        );
        return;
      }
    }
    if (!mounted) return;
    setState(() => _showForm = false);
  }

  Color _parseHex(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final val = int.tryParse(cleaned, radix: 16);
    if (val == null) return VabcColors.cerulean;
    return Color(0xFF000000 | val);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final state = widget.state;
        final deps = state.dependents;
        final canAdd = deps.length < VabcAppState.maxDependents;
        final bottomInset = MediaQuery.of(context).viewInsets.bottom;

        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                VabcSheetChrome(
                  title: state.strings.whosVisitingTitle,
                  subtitle: state.strings.whosVisitingSub(
                    deps.length,
                    VabcAppState.maxDependents,
                  ),
                ),
                const SizedBox(height: 14),
                if (!_showForm) ...<Widget>[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      _AvatarTile(
                        name: state.patient.fullName.isEmpty
                            ? 'Myself'
                            : state.patient.fullName,
                        role: 'Primary',
                        color: VabcColors.navy,
                        selected: state.activeDependentId == null,
                        onTap: () {
                          state.selectActiveProfile(null);
                          Navigator.of(context).pop();
                        },
                      ),
                      ...deps.map(
                        (d) => _AvatarTile(
                          name: d.fullName,
                          role: d.relationship,
                          color: _parseHex(d.avatarColor),
                          selected: state.activeDependentId == d.id,
                          onTap: () {
                            state.selectActiveProfile(d.id);
                            Navigator.of(context).pop();
                          },
                          onEdit: () => _openEditForm(d),
                        ),
                      ),
                      if (canAdd)
                        _AddAvatarTile(onTap: _openAddForm),
                    ],
                  ),
                ] else ...<Widget>[
                  VabcCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          _editingId == null
                              ? 'New Family Dependent'
                              : 'Edit Dependent',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _relationship,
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
                                    setState(() => _relationship = v);
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _sex,
                                decoration:
                                    const InputDecoration(labelText: 'Sex'),
                                items: const <String>['Male', 'Female']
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
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _ageCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Age (yrs)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _weightCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Weight (kg)',
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_error != null) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: p.cat3Fg,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    setState(() => _showForm = false),
                                child: const Text('Cancel'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: _saveForm,
                                child: const Text('Save Dependent'),
                              ),
                            ),
                          ],
                        ),
                        if (_editingId != null) ...<Widget>[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () async {
                              final id = _editingId!;
                              await state.removeDependent(id);
                              if (!mounted) return;
                              setState(() => _showForm = false);
                            },
                            icon: Icon(
                              CupertinoIcons.trash,
                              size: 16,
                              color: p.cat3Fg,
                            ),
                            label: Text(
                              'Remove Dependent',
                              style: TextStyle(color: p.cat3Fg),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AvatarTile extends StatelessWidget {
  const _AvatarTile({
    required this.name,
    required this.role,
    required this.color,
    required this.selected,
    required this.onTap,
    this.onEdit,
  });

  final String name;
  final String role;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: onEdit,
          child: TactilePress(
            onTap: onTap,
            semanticButton: true,
            semanticLabel: '$name ($role)',
            child: Container(
              width: 96,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: selected ? p.ceruleanSoft : p.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? VabcColors.cerulean : p.border,
                  width: selected ? 1.8 : 0.8,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  Text(
                    role,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onEdit != null)
          Positioned(
            top: 4,
            right: 4,
            child: Tooltip(
              message: 'Edit dependent',
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border, width: 0.7),
                  ),
                  child: Icon(
                    CupertinoIcons.pencil,
                    size: 12,
                    color: p.heading,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AddAvatarTile extends StatelessWidget {
  const _AddAvatarTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return TactilePress(
      onTap: onTap,
      semanticButton: true,
      semanticLabel: 'Add Child or Dependent',
      child: CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: VabcColors.cerulean.withValues(alpha: 0.55),
          radius: 14,
        ),
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircleAvatar(
                radius: 22,
                backgroundColor: p.ceruleanSoft,
                child: Icon(
                  CupertinoIcons.plus,
                  size: 20,
                  color: p.ceruleanText,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '+ Add',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: p.ceruleanText,
                    ),
              ),
              Text(
                'Family',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const dashWidth = 5.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRoundedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
