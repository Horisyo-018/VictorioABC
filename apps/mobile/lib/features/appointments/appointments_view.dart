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
import '../../core/widgets/vabc_skeleton.dart';
import 'book_visit_sheet.dart';

/// Patient Appointments list grouped into Upcoming & Past Visits (Miller's Law).
class AppointmentsView extends StatelessWidget {
  const AppointmentsView({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final s = VabcStrings.of(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final appointments = state.appointments;
    final upcoming = appointments.where((a) => a.status == 'Booked').toList();
    final past = appointments.where((a) => a.status != 'Booked').toList();

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final reduce = VabcMotion.reduceMotion(context);
        return AnimatedSwitcher(
          duration: reduce ? Duration.zero : VabcMotion.quick,
          child: state.isLoadingPatientData
              ? const AppointmentsSkeletonView(
                  key: ValueKey<String>('appointments-skeleton'),
                )
              : ListView(
                  key: const ValueKey<String>('appointments-content'),
                  padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
                  children: <Widget>[
        TactileButton(
          heavyHaptic: true,
          child: ElevatedButton.icon(
            onPressed: () => showBookVisitSheet(context, state),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 52),
            ),
            icon: const Icon(CupertinoIcons.plus, size: 18),
            label: Text(s.bookClinicVisit),
          ),
        ),
        const SizedBox(height: 18),
        if (appointments.isEmpty)
          VabcCard(child: Text(s.noAppointmentsYet))
        else ...<Widget>[
          if (upcoming.isNotEmpty) ...<Widget>[
            VabcSectionHeader(title: s.upcomingVisitsHeader),
            ...upcoming.map(
              (apt) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AppointmentTile(
                  appointment: apt,
                  onCancel: () => state.cancelAppointment(apt.id),
                ),
              ),
            ),
          ],
          if (past.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            VabcSectionHeader(title: s.pastVisitsHeader),
            ...past.map(
              (apt) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AppointmentTile(
                  appointment: apt,
                  onCancel: () => state.cancelAppointment(apt.id),
                ),
              ),
            ),
          ],
        ],
      ],
    ),
        );
      },
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({
    required this.appointment,
    required this.onCancel,
  });

  final ClinicAppointment appointment;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final isBooked = appointment.status == 'Booked';
    final isCompleted = appointment.status == 'Completed';
    final statusColor = isCompleted
        ? p.mintText
        : isBooked
            ? p.ceruleanText
            : p.textSecondary;

    return VabcCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: isBooked ? VabcColors.cerulean : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: CupertinoIcons.calendar_today,
                size: 32,
                radius: 8,
                backgroundColor: isCompleted
                    ? p.mintSoft
                    : isBooked
                        ? p.ceruleanSoft
                        : p.surfaceSubtle,
                iconColor: statusColor,
                iconSize: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.visitTypeLabel(appointment.visitType),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              InlineStatusLabel(
                label: s.appointmentStatus(appointment.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${appointment.dateLabel} · ${appointment.timeSlot} · ${appointment.branchName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: p.navyText,
                  fontWeight: FontWeight.w500,
                  fontFeatures: VabcTheme.tabular,
                ),
          ),
          if (appointment.dependentName.isNotEmpty ||
              appointment.visitNote.isNotEmpty ||
              isBooked) ...<Widget>[
            const SizedBox(height: 8),
            Row(
              children: <Widget>[
                if (appointment.dependentName.isNotEmpty ||
                    appointment.visitNote.isNotEmpty)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: p.ceruleanSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          [
                            if (appointment.dependentName.isNotEmpty)
                              'For ${appointment.dependentName}',
                            if (appointment.visitNote.isNotEmpty)
                              appointment.visitNote,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: p.ceruleanText,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                if (isBooked) ...<Widget>[
                  const SizedBox(width: 8),
                  VabcSoftActionButton(
                    label: s.cancelVisit,
                    icon: CupertinoIcons.xmark_circle,
                    tone: VabcActionTone.destructive,
                    onTap: onCancel,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
