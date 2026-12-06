import 'package:flutter/material.dart';

import '../config/app_strings.dart';
import '../config/models.dart';
import '../theme/app_colors.dart';

/// Non-pill rectangular clinical DOH category banner with left accent bar.
class DohCategoryBadge extends StatelessWidget {
  const DohCategoryBadge({
    required this.category,
    this.compact = false,
    super.key,
  });

  final DohCategory category;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = VabcColors.of(context);
    final s = VabcStrings.of(context);
    final (bgColor, fgColor) = switch (category) {
      DohCategory.cat1 => (p.cat1Bg, p.cat1Fg),
      DohCategory.cat2 => (p.cat2Bg, p.cat2Fg),
      DohCategory.cat3 => (p.cat3Bg, p.cat3Fg),
    };

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: category.borderColor.withValues(alpha: p.isDark ? 0.65 : 0.5),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: category.borderColor, width: 3.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                category.icon,
                size: compact ? 15 : 17,
                color: fgColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  s.dohBadge(category),
                  style: TextStyle(
                    fontSize: compact ? 12 : 13,
                    letterSpacing: -0.1,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
