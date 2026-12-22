import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/config/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/clinical_tag.dart';
import '../../../core/widgets/ios_motion.dart';
import '../../../core/widgets/vabc_card.dart';

class WelcomeActionDock extends StatelessWidget {
  const WelcomeActionDock({
    required this.openCount,
    required this.nearestLabel,
    required this.onNearMe,
    required this.onFirstAid,
    required this.onSignUp,
    required this.onSignIn,
    super.key,
  });

  final int openCount;
  final String nearestLabel;
  final VoidCallback onNearMe;
  final VoidCallback onFirstAid;
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final stackVertically = MediaQuery.textScalerOf(context).scale(14) > 20;

    return VabcCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: VabcColors.mint.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.mintText,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.needUrgentCare,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              InlineStatusLabel(
                label: s.openCountLabel(openCount),
                color: p.mintText,
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            s.urgentNoAccountSubtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          if (stackVertically)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                UrgentDockTile(
                  title: s.victorioNearMe,
                  subtitle: nearestLabel,
                  icon: CupertinoIcons.location_fill,
                  surfaceColor: p.ceruleanSoft,
                  borderColor: VabcColors.cerulean.withValues(alpha: 0.32),
                  iconBoxColor: VabcColors.cerulean,
                  iconColor: Colors.white,
                  onTap: onNearMe,
                ),
                const SizedBox(height: 10),
                UrgentDockTile(
                  title: s.firstAidGuest,
                  subtitle: s.firstAidQuickSubtitle,
                  icon: Icons.health_and_safety_rounded,
                  surfaceColor: p.mintSoft,
                  borderColor: VabcColors.mint.withValues(alpha: 0.55),
                  iconBoxColor: VabcColors.mint,
                  iconColor: VabcColors.navyDark,
                  onTap: onFirstAid,
                ),
              ],
            )
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: UrgentDockTile(
                      title: s.victorioNearMe,
                      subtitle: nearestLabel,
                      icon: CupertinoIcons.location_fill,
                      surfaceColor: p.ceruleanSoft,
                      borderColor: VabcColors.cerulean.withValues(alpha: 0.32),
                      iconBoxColor: VabcColors.cerulean,
                      iconColor: Colors.white,
                      onTap: onNearMe,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: UrgentDockTile(
                      title: s.firstAidGuest,
                      subtitle: s.firstAidQuickSubtitle,
                      icon: Icons.health_and_safety_rounded,
                      surfaceColor: p.mintSoft,
                      borderColor: VabcColors.mint.withValues(alpha: 0.55),
                      iconBoxColor: VabcColors.mint,
                      iconColor: VabcColors.navyDark,
                      onTap: onFirstAid,
                    ),
                  ),
                ],
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(),
          ),
          TactileButton(
            heavyHaptic: true,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: VabcColors.cerulean.withValues(alpha: 0.24),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: onSignUp,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                ),
                child: Text(s.signUp),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TactileButton(
            child: OutlinedButton(
              onPressed: onSignIn,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                backgroundColor: p.isDark ? p.surfaceElevated : p.canvas,
                foregroundColor: p.heading,
                side: BorderSide(
                  color: p.border.withValues(alpha: 0.9),
                ),
              ),
              child: Text(s.signIn),
            ),
          ),
        ],
      ),
    );
  }
}

class UrgentDockTile extends StatelessWidget {
  const UrgentDockTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.surfaceColor,
    required this.borderColor,
    required this.iconBoxColor,
    required this.iconColor,
    required this.onTap,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color surfaceColor;
  final Color borderColor;
  final Color iconBoxColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);

    return TactilePress(
      onTap: onTap,
      pressScale: 0.96,
      semanticButton: true,
      semanticLabel: '$title, $subtitle',
      child: Container(
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: 0.9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBoxColor,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                Icon(
                  CupertinoIcons.chevron_forward,
                  size: 14,
                  color: p.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 13.5,
                        color: p.heading,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: VabcTheme.tabular,
                        color: p.textSecondary,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SignUpProgressBar extends StatelessWidget {
  const SignUpProgressBar({
    required this.currentStep,
    required this.reduce,
    super.key,
  });

  final int currentStep;
  final bool reduce;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final factor = ((currentStep + 1) / 3).clamp(0.0, 1.0);
    final labels = <String>[
      s.progressInfo,
      s.progressBranch,
      s.progressConsent,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Container(
            height: 6,
            color: p.surfaceSubtle,
            alignment: Alignment.centerLeft,
            child: AnimatedFractionallySizedBox(
              duration: reduce ? Duration.zero : VabcMotion.standard,
              curve: VabcMotion.easeOut,
              widthFactor: factor,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: VabcColors.cerulean,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: labels.asMap().entries.map((entry) {
            final idx = entry.key;
            final active = idx <= currentStep;
            final align = idx == 0
                ? TextAlign.left
                : idx == 2
                    ? TextAlign.right
                    : TextAlign.center;
            return Expanded(
              child: Text(
                entry.value,
                textAlign: align,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontFeatures: VabcTheme.tabular,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? p.ceruleanText : p.textMuted,
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ],
    );
  }
}

class AccessibleCheckboxRow extends StatelessWidget {
  const AccessibleCheckboxRow({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 44,
              height: 44,
              child: Checkbox(
                value: value,
                activeColor: VabcColors.cerulean,
                onChanged: (v) => onChanged(v ?? false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthValidationBanner extends StatelessWidget {
  const AuthValidationBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    return Semantics(
      liveRegion: true,
      child: AccentInfoStrip(
        accentColor: p.cat3Fg,
        backgroundColor: p.cat3Bg,
        child: Row(
          children: <Widget>[
            Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: p.cat3Fg,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.cat3Fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
