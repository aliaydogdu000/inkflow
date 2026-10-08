import 'package:flutter/material.dart';

/// Stat card shared by the Reports Overview and Payments screens: hairline
/// card, small label with an [accent] dot, big number, optional subtitle.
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
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            SizedBox(height: compact ? 10 : 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: compact ? textTheme.headlineSmall : textTheme.displaySmall,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

