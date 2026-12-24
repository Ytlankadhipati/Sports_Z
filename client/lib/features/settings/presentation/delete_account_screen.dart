import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../data/m2_settings_repository.dart';

/// ST06 Delete account: schedule or cancel a 30-day account deletion request.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _reasonController = TextEditingController();
  DeletionStatus? _status;
  bool _submitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _schedule() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final res = await ref
          .read(m2SettingsRepositoryProvider)
          .requestDeletion(reason: _reasonController.text.trim());
      if (!mounted) return;
      setState(() {
        _status = res;
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deletion scheduled (30 days)')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Request failed: $e')));
    }
  }

  Future<void> _cancel() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final res = await ref.read(m2SettingsRepositoryProvider).cancelDeletion();
      if (!mounted) return;
      setState(() {
        _status = res;
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deletion cancelled')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Cancel failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheduled = _status?.status == 'scheduled';
    return Scaffold(
      appBar: AppBar(title: const Text('Delete account')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scheduled
                      ? 'Deletion scheduled'
                      : 'Permanently delete account',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: AppSpacing.s),
                Text(
                  scheduled
                      ? 'Your account is scheduled for deletion on ${_status!.scheduledFor ?? 'a future date'}. You can cancel anytime before then.'
                      : 'Deleting your account schedules permanent removal after 30 days. You can cancel during the grace period.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.l),
                if (!scheduled) ...[
                  TextField(
                    controller: _reasonController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Reason (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  AppButton(
                    _submitting ? 'Submitting...' : 'Schedule deletion',
                    variant: AppButtonVariant.destructive,
                    onPressed: _submitting ? null : _schedule,
                  ),
                ] else
                  AppButton(
                    _submitting ? 'Cancelling...' : 'Cancel deletion',
                    variant: AppButtonVariant.secondary,
                    onPressed: _submitting ? null : _cancel,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
