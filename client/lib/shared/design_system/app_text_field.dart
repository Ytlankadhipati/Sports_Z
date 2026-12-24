import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Input with a visible label (never placeholder-only).
class AppTextField extends StatelessWidget {
  final String label;
  final String? hint;
  final String? helper;
  final String? errorText;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final bool obscure;
  final bool enabled;
  final int maxLines;
  final int? maxLength;
  final Widget? suffix;

  const AppTextField({
    super.key,
    required this.label,
    this.hint,
    this.helper,
    this.errorText,
    this.controller,
    this.onChanged,
    this.validator,
    this.keyboardType,
    this.obscure = false,
    this.enabled = true,
    this.maxLines = 1,
    this.maxLength,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.labelLarge),
        const SizedBox(height: AppSpacing.s),
        TextFormField(
          controller: controller,
          onChanged: onChanged,
          validator: validator,
          keyboardType: keyboardType,
          obscureText: obscure,
          enabled: enabled,
          maxLines: obscure ? 1 : maxLines,
          maxLength: maxLength,
          style: AppText.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            suffixIcon: suffix,
            counterText: '',
            fillColor: enabled
                ? AppColors.background
                : AppColors.backgroundSecondary,
          ),
        ),
        if (helper != null && errorText == null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(helper!, style: AppText.bodySmall),
        ],
      ],
    );
  }
}
