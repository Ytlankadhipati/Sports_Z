import 'package:flutter/material.dart';

import '../../../../shared/theme/app_theme.dart';

/// Minimal themed placeholder for Coach Dashboard (M-B1 scope).
class CoachDashboardScreen extends StatelessWidget {
  const CoachDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Coach Dashboard'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.sports_outlined,
                size: 48,
                color: AppColors.gold,
              ),
              const SizedBox(height: 16),
              Text('Coach Dashboard', style: AppTypography.h2),
              const SizedBox(height: 8),
              Text(
                'Coach roster and athlete management will appear here.',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text(
                  'Go back',
                  style: TextStyle(color: AppColors.deepAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
