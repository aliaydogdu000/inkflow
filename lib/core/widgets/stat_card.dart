import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Gradient stat card shared by the Reports Overview and Home Dashboard
/// screens — same visual language (accent-tinted gradient, big number,
/// optional subtitle).
class StatCard extends StatelessWidget {
  final Color accent;
  final String title;
  final String value;
  final String? subtitle;
  final bool compact;

  const StatCard({
    super.key,
    required this.accent,
    required this.title,
    required this.value,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.15),
            accent.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 12 : 14,
              fontWeight: FontWeight.bold,
              color: colors.onSurfaceAt(0.7),
              letterSpacing: 1.1,
            ),
          ),
          SizedBox(height: compact ? 8 : 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: compact ? 26 : 36,
                fontWeight: FontWeight.w900,
                color: colors.onSurface,
                letterSpacing: -0.5,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceAt(0.5)),
            ),
          ],
        ],
      ),
    );
  }
}
