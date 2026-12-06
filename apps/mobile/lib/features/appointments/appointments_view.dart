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
import 'book_visit_sheet.dart';

/// Patient Appointments list & cross-branch booking entry (zero pills).
class AppointmentsView extends StatelessWidget {
  const AppointmentsView({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    final s = VabcStrings.of(context);
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final appointments = state.appointments;

    return ListView(
      padding: EdgeInsets.fromLTRB(18, 4, 18, bottomPad + 80),
      children: <Widget>[
        TactileButton(
          child: ElevatedButton.icon(
            onPressed: () => showBookVisitSheet(context, state),
            icon: const Icon(CupertinoIcons.plus, size: 18),
            label: Text(s.bookClinicVisit),
          ),
        ),
        const SizedBox(height: 16),
        if (appointments.isEmpty)
          VabcCard(
            child: Text(s.noAppointmentsYet),
          )
        else
          ...appointments.map(
            (apt) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _AppointmentTile(
                appointment: apt,
                onCancel: () => state.cancelAppointment(apt.id),
              ),
            ),
          ),
      ],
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: CupertinoIcons.calendar_today,
                size: 34,
                radius: 9,
                backgroundColor: isCompleted
                    ? p.mintSoft
                    : isBooked
                        ? p.ceruleanSoft
                        : p.surfaceSubtle,
                iconColor: statusColor,
                iconSize: 17,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.visitTypeLabel(appointment.visitType),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              InlineStatusLabel(
                label: s.appointmentStatus(appointment.status),
                color: statusColor,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${appointment.dateLabel} · ${appointment.timeSlot}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontFeatures: VabcTheme.tabular,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            s.branchLine(appointment.branchCode, appointment.branchName),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: p.navyText,
                ),
          ),
          if (appointment.hasAttachedTriage) ...<Widget>[
            const SizedBox(height: 8),
            AccentInfoStrip(
              accentColor: p.mintText,
              backgroundColor: p.mintSoft,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                s.triageAttachedNote,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.mintText,
                ),
              ),
            ),
          ],
          if (isBooked) ...<Widget>[
            const SizedBox(height: 10),
            const Divider(),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onCancel,
                style: TextButton.styleFrom(
                  foregroundColor: p.cat3Fg,
                ),
                child: Text(s.cancelVisit),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
