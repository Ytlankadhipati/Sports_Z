import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../design_system/app_button.dart';

/// Skeleton list that keeps the expected layout while loading.
class LoadingView extends StatelessWidget {
  final int items;
  const LoadingView({super.key, this.items = 6});

  @override
  Widget build(BuildContext context) => ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.l),
        itemCount: items,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.m),
        itemBuilder: (_, __) => Container(
          height: 72,
          decoration: BoxDecoration(
            color: AppColors.backgroundSecondary,
            borderRadius: AppRadius.cardAll,
          ),
        ),
      );
}

class _CenteredMessage extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _CenteredMessage({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: iconColor),
            const SizedBox(height: AppSpacing.l),
            Text(title, style: AppText.h3, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.s),
            Text(message, style: AppText.bodySmall, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xxl),
              AppButton(actionLabel!, onPressed: onAction, expand: false),
            ],
          ]),
        ),
      );
}

class EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => _CenteredMessage(
        icon: icon,
        iconColor: AppColors.textMuted,
        title: title,
        message: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}

/// Never shows technical errors (no "500 Internal Server Error").
class ErrorView extends StatelessWidget {
  final Object? error;
  final VoidCallback? onRetry;
  const ErrorView({super.key, this.error, this.onRetry});

  String get _message {
    final e = error;
    if (e is ApiException) {
      if (e.code == 'network_error') {
        return 'Check your internet connection and try again.';
      }
      if (e.status == 401 || e.status == 403) {
        return 'You do not have access to this. Please sign in again.';
      }
    }
    return 'Please try again.';
  }

  @override
  Widget build(BuildContext context) => _CenteredMessage(
        icon: Icons.error_outline,
        iconColor: AppColors.error,
        title: 'Something went wrong',
        message: _message,
        actionLabel: onRetry == null ? null : 'Try again',
        onAction: onRetry,
      );
}
