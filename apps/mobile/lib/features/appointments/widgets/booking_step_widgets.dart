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

class BookingReviewRow extends StatelessWidget {
  const BookingReviewRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
    super.key,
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
