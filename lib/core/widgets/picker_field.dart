import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A tappable field that opens a picker (date, time, photo) and looks like
/// the theme's text inputs: same fill, hairline border, radius and icon
/// color. [value] null shows [placeholder] in the muted grey.
class PickerField extends StatelessWidget {
  final IconData icon;
  final String placeholder;
  final String? value;
  final VoidCallback onTap;
  final Widget? leading;
  final Widget? trailing;

  const PickerField({
    super.key,
    required this.icon,
    required this.placeholder,
    required this.onTap,
    this.value,
    this.leading,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final appColors = AppColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AppRadius.md);

    return Material(
      color: appColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: appColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                leading ?? Icon(icon, color: appColors.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    value ?? placeholder,
                    style: textTheme.bodyLarge?.copyWith(
                      color: value == null ? appColors.muted : null,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
