import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One row of a grouped list: consecutive [GroupedTile]s read as a single
/// hairline-bordered card with inset dividers between rows. Works inside a
/// lazy `ListView.builder` — each row only needs to know whether it is the
/// [first] and/or [last] of its group.
class GroupedTile extends StatelessWidget {
  final Widget child;
  final bool first;
  final bool last;
  final VoidCallback? onTap;

  const GroupedTile({
    super.key,
    required this.child,
    required this.first,
    required this.last,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    const radius = Radius.circular(AppRadius.lg);
    final shape = BorderRadius.vertical(
      top: first ? radius : Radius.zero,
      bottom: last ? radius : Radius.zero,
    );
    final side = BorderSide(color: appColors.line);

    return Container(
      decoration: BoxDecoration(
        color: appColors.card,
        borderRadius: shape,
        border: Border(
          left: side,
          right: side,
          top: first ? side : BorderSide.none,
          bottom: last ? side : BorderSide.none,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: shape,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: last ? null : Border(bottom: BorderSide(color: appColors.line)),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
