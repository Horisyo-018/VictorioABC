import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ios_motion.dart';
import '../appointments/appointments_view.dart';
import '../vaccine_schedule/pep_schedule_view.dart';

/// Visits hub combining PEP Schedule stepper and Cross-Branch Appointments (Tab 3).
class VisitsScreen extends StatefulWidget {
  const VisitsScreen({required this.state, super.key});

  final VabcAppState state;

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  int _sectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final topPad = MediaQuery.paddingOf(context).top;
    final reduce = VabcMotion.reduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(18, topPad + 16, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              VabcSectionHeader(
                title: s.visitsEyebrow,
                padding: const EdgeInsets.only(bottom: 4),
              ),
              Text(
                s.visitsTitle,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _sectionIndex,
                  backgroundColor: p.surfaceSubtle,
                  thumbColor: p.surfaceElevated,
                  children: <int, Widget>{
                    0: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.timeline_rounded,
                            size: 15,
                            color: p.heading,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              s.pepScheduleTab,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.heading,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    1: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 6,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            CupertinoIcons.calendar,
                            size: 15,
                            color: p.heading,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              s.appointmentsTab,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: p.heading,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  },
                  onValueChanged: (value) {
                    if (value != null) {
                      setState(() => _sectionIndex = value);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: reduce ? Duration.zero : VabcMotion.quick,
            switchInCurve: VabcMotion.easeOut,
            child: _sectionIndex == 0
                ? KeyedSubtree(
                    key: const ValueKey<int>(0),
                    child: PepScheduleView(state: widget.state),
                  )
                : KeyedSubtree(
                    key: const ValueKey<int>(1),
                    child: AppointmentsView(state: widget.state),
                  ),
          ),
        ),
      ],
    );
  }
}
