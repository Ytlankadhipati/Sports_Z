import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// M5 achievement list. Uses the shared authenticated Dio client through M5Repository.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({
    super.key,
    this.repository,
    this.openAddOnStart = false,
  });
  final M5Repository? repository;
  final bool openAddOnStart;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    title: 'Achievements',
    repository: repository,
    openAddOnStart: openAddOnStart,
    icon: Icons.emoji_events_outlined,
    emptyText: 'No achievements yet. Tap Add to showcase your milestones.',
    addLabel: 'Add Achievement',
    load: (repo) => repo.achievements(),
    subtitleBuilder: (row) {
      final type = row['achievement_type'] ?? 'general';
      final status = row['verification_status'] ?? 'pending';
      return '$type • $status';
    },
    onAdd: (ctx, repo) => _showAddDialog(ctx, repo),
    onDelete: (repo, row) => repo.deleteAchievement('${row['public_id']}'),
  );

  Future<bool> _showAddDialog(BuildContext context, M5Repository repo) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    var type = 'general';

    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Add Achievement'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'general', child: Text('General')),
                    DropdownMenuItem(
                      value: 'tournament',
                      child: Text('Tournament'),
                    ),
                    DropdownMenuItem(value: 'medal', child: Text('Medal')),
                    DropdownMenuItem(value: 'award', child: Text('Award')),
                    DropdownMenuItem(value: 'record', child: Text('Record')),
                  ],
                  onChanged: (v) => type = v ?? 'general',
                ),
                TextFormField(
                  controller: descCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              await repo.addAchievement({
                'title': titleCtrl.text.trim(),
                'achievement_type': type,
                if (descCtrl.text.trim().isNotEmpty)
                  'description': descCtrl.text.trim(),
              });
              if (dlgCtx.mounted) Navigator.pop(dlgCtx, true);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    return saved ?? false;
  }
}
