import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/turkish_case.dart';

/// Small uppercase mono caption above a group: "// BUGÜN". The slashes are
/// a separate, fainter run so the label itself stays a plain string (and
/// findable as such in tests).
class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.sectionLabel(context);
    // Shrink-wrapped, no Flexible: labels are short, and callers put this
    // inside Rows that give it unbounded width.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('// ', style: style.copyWith(color: AppColors.of(context).faint)),
        Text(
          // Not String.toUpperCase(): that renders "Dil" as "DIL" in Turkish.
          toUpperCaseForLocale(text, Localizations.localeOf(context)),
          style: style,
        ),
      ],
    );
  }
}
