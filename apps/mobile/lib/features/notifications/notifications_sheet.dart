import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/config/app_strings.dart';
import '../../core/config/models.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/clinical_tag.dart';
import '../../core/widgets/ios_motion.dart';
import '../../core/widgets/vabc_card.dart';
import '../../core/widgets/vabc_skeleton.dart';

/// Opens the PEP dose reminder & appointment notification drawer (zero pills).
Future<void> showNotificationsSheet(
  BuildContext context,
  VabcAppState state,
) {
  return showVabcSheet<void>(
    context: context,
    builder: (_) => NotificationsSheet(state: state),
  );
}

class NotificationsSheet extends StatelessWidget {
  const NotificationsSheet({required this.state, super.key});

  final VabcAppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final p = VabcColors.of(context);
        final s = state.strings;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                VabcSheetChrome(
                  title: s.remindersTitle,
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${state.unreadNotificationsCount} ${s.unread}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: state.unreadNotificationsCount > 0
                                  ? p.ceruleanText
                                  : p.textMuted,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    VabcSoftActionButton(
                      label: s.markAllRead,
                      icon: CupertinoIcons.checkmark_alt_circle,
                      onTap: state.unreadNotificationsCount > 0
                          ? state.markAllNotificationsRead
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: AnimatedSwitcher(
                    duration: VabcMotion.reduceMotion(context)
                        ? Duration.zero
                        : VabcMotion.quick,
                    child: state.isLoadingPatientData
                        ? const NotificationsSkeletonView(
                            key: ValueKey<String>('notifications-skeleton'),
                          )
                        : ListView.separated(
                            key: const ValueKey<String>(
                              'notifications-content',
                            ),
                            shrinkWrap: true,
                            itemCount: state.notifications.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) => _NotificationTile(
                              item: state.notifications[index],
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
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final AppNotification item;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);

    return VabcCard(
      borderColor:
          item.isUrgent && !item.isRead ? VabcColors.cerulean : null,
      backgroundColor: item.isRead ? p.surface : p.ceruleanSoft,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              VabcTintedIconBox(
                icon: item.isUrgent
                    ? CupertinoIcons.bell_fill
                    : CupertinoIcons.bell,
                size: 32,
                radius: 9,
                iconSize: 16,
                backgroundColor: item.isRead ? p.canvas : p.surface,
                iconColor: item.isUrgent ? p.ceruleanText : p.navyText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (!item.isRead)
                InlineStatusLabel(
                  label: s.unread,
                  color: p.ceruleanText,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            item.body,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            item.timestampLabel,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
