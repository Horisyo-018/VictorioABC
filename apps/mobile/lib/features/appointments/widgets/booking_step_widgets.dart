import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/config/models.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/clinical_tag.dart';
import '../../../core/widgets/ios_motion.dart';

class BranchPickerCard extends StatelessWidget {
  const BranchPickerCard({
    required this.branch,
    required this.distanceKm,
    required this.travelMinutes,
    required this.badgeText,
    required this.badgeColor,
    required this.isSelected,
    required this.onTap,
    super.key,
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
                            branch.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                      '${distanceKm.toStringAsFixed(1)} km · ${travelMinutes}m · ${branch.hours}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: p.ceruleanText,
                            fontFeatures: VabcTheme.tabular,
                            fontWeight: FontWeight.w600,
                          ),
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

class BookingReviewRow extends StatelessWidget {
  const BookingReviewRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.actionLabel,
    required this.onAction,
    this.subtitle,
    super.key,
  });

  final IconData icon;
  final String title;
  final String value;
  final String? subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final sub = subtitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(icon, size: 17, color: p.ceruleanText),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                      ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                ),
                if (sub != null && sub.isNotEmpty)
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
