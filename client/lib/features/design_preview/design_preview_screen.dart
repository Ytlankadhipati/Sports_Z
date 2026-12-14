import 'package:flutter/material.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../shared/design_system/app_button.dart';
import '../../shared/design_system/app_card.dart';
import '../../shared/design_system/app_chip.dart';
import '../../shared/design_system/app_text_field.dart';
import '../../shared/design_system/settings_row.dart';
import '../../shared/design_system/verification_badge.dart';

/// Temporary screen to eyeball every shared component. Not part of the PDF's
/// 113 screens: do not ship it in release builds.
class DesignPreviewScreen extends StatefulWidget {
  const DesignPreviewScreen({super.key});
  @override
  State<DesignPreviewScreen> createState() => _DesignPreviewScreenState();
}

class _DesignPreviewScreenState extends State<DesignPreviewScreen> {
  bool _toggle = true;
  String _selectedSport = 'Cricket';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design preview')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          Text('Display', style: AppText.h1),
          const SizedBox(height: AppSpacing.l),
          const AppButton('Primary'),
          const SizedBox(height: AppSpacing.s),
          const AppButton('Secondary', variant: AppButtonVariant.secondary),
          const SizedBox(height: AppSpacing.s),
          const AppButton('Tertiary', variant: AppButtonVariant.tertiary),
          const SizedBox(height: AppSpacing.s),
          const AppButton(
            'Delete account',
            variant: AppButtonVariant.destructive,
          ),
          const SizedBox(height: AppSpacing.s),
          const AppButton('Loading', loading: true, onPressed: null),
          const SizedBox(height: AppSpacing.xxl),
          const AppTextField(label: 'Full name', hint: 'Enter your name'),
          const SizedBox(height: AppSpacing.l),
          const AppTextField(label: 'Email', errorText: 'Enter a valid email'),
          const SizedBox(height: AppSpacing.xxl),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              AppChip(
                'Cricket',
                selected: _selectedSport == 'Cricket',
                onTap: () {
                  setState(() {
                    _selectedSport = 'Cricket';
                  });
                },
              ),
              AppChip(
                'Football',
                selected: _selectedSport == 'Football',
                onTap: () {
                  setState(() {
                    _selectedSport = 'Football';
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in VerificationState.values) VerificationBadge(s),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          AppCard(
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.notifications_outlined,
                  title: 'Push notifications',
                  subtitle: 'Updates about your activity',
                  trailing: Switch(
                    value: _toggle,
                    onChanged: (v) => setState(() => _toggle = v),
                  ),
                ),
                const Divider(),
                SettingsRow(
                  icon: Icons.lock_outline,
                  title: 'Security',
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Design preview only')),
                  ),
                ),
                const Divider(),
                SettingsRow(
                  icon: Icons.delete_outline,
                  title: 'Delete account',
                  destructive: true,
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Design preview only')),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
