import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/m2_settings_repository.dart';

/// N02 Notification Preferences screen.
class NotificationPrefsScreen extends ConsumerStatefulWidget {
  const NotificationPrefsScreen({super.key});

  @override
  ConsumerState<NotificationPrefsScreen> createState() =>
      _NotificationPrefsScreenState();
}

class _NotificationPrefsScreenState
    extends ConsumerState<NotificationPrefsScreen> {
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Preferences saved')));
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
      appBar: AppBar(title: const Text('Notification preferences')),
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
                      _toggle(
                        'Push notifications',
                        'Receive alerts on your device',
                        _prefs!.pushEnabled,
                        (v) => _prefs = _prefs!.copyWith(pushEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Email notifications',
                        'Receive updates by email',
                        _prefs!.emailEnabled,
                        (v) => _prefs = _prefs!.copyWith(emailEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Messages',
                        'New chats and replies',
                        _prefs!.messagesEnabled,
                        (v) => _prefs = _prefs!.copyWith(messagesEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Connections',
                        'Requests and coach invites',
                        _prefs!.connectionsEnabled,
                        (v) => _prefs = _prefs!.copyWith(connectionsEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Events',
                        'Upcoming trials and competitions',
                        _prefs!.eventsEnabled,
                        (v) => _prefs = _prefs!.copyWith(eventsEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Opportunities',
                        'Matching scholarships and scouts',
                        _prefs!.opportunitiesEnabled,
                        (v) =>
                            _prefs = _prefs!.copyWith(opportunitiesEnabled: v),
                      ),
                      const Divider(),
                      _toggle(
                        'Verification',
                        'Status changes on submitted proof',
                        _prefs!.verificationEnabled,
                        (v) =>
                            _prefs = _prefs!.copyWith(verificationEnabled: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  _saving ? 'Saving...' : 'Save preferences',
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
    );
  }

  Widget _toggle(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onUpdate,
  ) => SwitchListTile(
    activeThumbColor: AppColors.gold,
    title: Text(title),
    subtitle: Text(subtitle),
    value: value,
    onChanged: (v) => setState(() => onUpdate(v)),
  );
}
