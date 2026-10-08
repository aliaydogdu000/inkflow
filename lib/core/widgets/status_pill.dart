import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small rounded label for a status ("Onaylandı", "Ödendi", "SKT geçti"):
/// text in [color] on a soft tint of the same color. With [outlined] it
/// drops the tint for a hairline border — used for secondary facts next to
/// a primary status so the two don't compete.
class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool outlined;

  const StatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: outlined ? Colors.transparent : appColors.tint(color),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: outlined ? Border.all(color: appColors.line) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
