import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/m2_settings_repository.dart';

/// ST04 Communication preferences screen.
class CommunicationPrefsScreen extends ConsumerStatefulWidget {
  const CommunicationPrefsScreen({super.key});

  @override
  ConsumerState<CommunicationPrefsScreen> createState() =>
      _CommunicationPrefsScreenState();
}

class _CommunicationPrefsScreenState
    extends ConsumerState<CommunicationPrefsScreen> {
  NotificationPrefs? _prefs;
  Object? _error;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await ref.read(m2SettingsRepositoryProvider).fetchPrefs();
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _save() async {
    final prefs = _prefs;
    if (prefs == null || _saving) return;
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(m2SettingsRepositoryProvider)
          .savePrefs(prefs);
      if (!mounted) return;
      setState(() {
        _prefs = saved;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Communication settings saved')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Communication')),
      body: _loading
          ? const LoadingView()
          : _error != null
          ? ErrorView(error: _error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      SwitchListTile(
                        activeThumbColor: AppColors.gold,
                        title: const Text('Allow direct messages'),
                        subtitle: const Text(
                          'Let connections message you directly',
                        ),
                        value: _prefs!.allowDirectMessages,
                        onChanged: (v) => setState(
                          () =>
                              _prefs = _prefs!.copyWith(allowDirectMessages: v),
                        ),
                      ),
                      const Divider(),
                      SwitchListTile(
                        activeThumbColor: AppColors.gold,
                        title: const Text('Allow connection requests'),
                        subtitle: const Text(
                          'Let other athletes send you requests',
                        ),
                        value: _prefs!.allowConnectionRequests,
                        onChanged: (v) => setState(
                          () => _prefs = _prefs!.copyWith(
                            allowConnectionRequests: v,
                          ),
                        ),
                      ),
                      const Divider(),
                      SwitchListTile(
                        activeThumbColor: AppColors.gold,
                        title: const Text('Allow coach invites'),
                        subtitle: const Text(
                          'Let verified coaches request to link',
                        ),
                        value: _prefs!.allowCoachInvites,
                        onChanged: (v) => setState(
                          () => _prefs = _prefs!.copyWith(allowCoachInvites: v),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  _saving ? 'Saving...' : 'Save settings',
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
    );
  }
}
