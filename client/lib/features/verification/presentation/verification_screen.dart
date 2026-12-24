import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// Athlete verification request history and status list.
class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key, this.repository});
  final M5Repository? repository;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    title: 'Verification Centre',
    repository: repository,
    icon: Icons.verified_user_outlined,
    emptyText:
        'No verification requests yet. Tap Request to submit one for review.',
    addLabel: 'Request',
    load: (repo) => repo.verification(),
    subtitleBuilder: (row) {
      final status = row['status'] ?? 'pending';
      final note = row['note'];
      return note != null && '$note'.isNotEmpty ? '$status • $note' : '$status';
    },
    trailingBuilder: (ctx, repo, row, refresh) {
      final status = row['status']?.toString();
      if (status != 'rejected' && status != 'needs_info') return null;
      return TextButton(
        onPressed: () async {
          await repo.resubmitVerification('${row['public_id']}');
          refresh();
        },
        child: const Text('Resubmit'),
      );
    },
    onAdd: (ctx, repo) => _showRequestDialog(ctx, repo),
  );

  Future<bool> _showRequestDialog(
    BuildContext context,
    M5Repository repo,
  ) async {
    final noteCtrl = TextEditingController();
    var domain = 'identity';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Request Verification'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: domain,
              decoration: const InputDecoration(labelText: 'Domain'),
              items: const [
                DropdownMenuItem(value: 'identity', child: Text('Identity')),
                DropdownMenuItem(
                  value: 'sport_profile',
                  child: Text('Sport Profile'),
                ),
                DropdownMenuItem(
                  value: 'performance',
                  child: Text('Performance'),
                ),
                DropdownMenuItem(
                  value: 'achievement',
                  child: Text('Achievement'),
                ),
                DropdownMenuItem(value: 'document', child: Text('Document')),
              ],
              onChanged: (v) => domain = v ?? 'identity',
            ),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await repo.requestVerification({
                'domain': domain,
                if (noteCtrl.text.trim().isNotEmpty)
                  'note': noteCtrl.text.trim(),
              });
              if (dlgCtx.mounted) Navigator.pop(dlgCtx, true);
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    return saved ?? false;
  }
}
