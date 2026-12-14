import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum AppButtonVariant { primary, secondary, tertiary, destructive }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool loading;
  final IconData? icon;
  final bool expand;

  const AppButton(
    this.label, {
    super.key,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.loading = false,
    this.icon,
    this.expand = true,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.medium),
    );
    const size = Size(0, 50);

    late final Color fg;
    late final ButtonStyle style;
    switch (variant) {
      case AppButtonVariant.primary:
        fg = Colors.white;
        style = ElevatedButton.styleFrom(
          backgroundColor: AppColors.gold,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          foregroundColor: fg,
          minimumSize: size,
          elevation: 0,
          shape: shape,
        );
      case AppButtonVariant.destructive:
        fg = Colors.white;
        style = ElevatedButton.styleFrom(
          backgroundColor: AppColors.error,
          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.textMuted,
          foregroundColor: fg,
          minimumSize: size,
          elevation: 0,
          shape: shape,
        );
      case AppButtonVariant.secondary:
        fg = AppColors.gold;
        style = OutlinedButton.styleFrom(
          foregroundColor: fg,
          minimumSize: size,
          side: BorderSide(color: disabled ? AppColors.border : AppColors.gold),
          shape: shape,
        );
      case AppButtonVariant.tertiary:
        fg = AppColors.gold;
        style = TextButton.styleFrom(
          foregroundColor: fg,
          minimumSize: const Size(0, 44),
          shape: shape,
        );
    }

    final child = loading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: AppSpacing.s),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppText.button.copyWith(
                    color: disabled ? AppColors.textMuted : fg,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final Widget button = switch (variant) {
      AppButtonVariant.primary ||
      AppButtonVariant.destructive => ElevatedButton(
        onPressed: disabled ? null : onPressed,
        style: style,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: disabled ? null : onPressed,
        style: style,
        child: child,
      ),
      AppButtonVariant.tertiary => TextButton(
        onPressed: disabled ? null : onPressed,
        style: style,
        child: child,
      ),
    };

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
