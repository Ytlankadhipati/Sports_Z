import 'package:flutter/material.dart';

import '../data/m5_repository.dart';
import 'm5_records_screen.dart';

class PerformanceScreen extends StatelessWidget {
  const PerformanceScreen({
    super.key,
    this.repository,
    this.openAddOnStart = false,
  });
  final M5Repository? repository;
  final bool openAddOnStart;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    title: 'My Performance',
    repository: repository,
    openAddOnStart: openAddOnStart,
    icon: Icons.bar_chart,
    emptyText: 'No performance records yet. Tap Add to log your first metric.',
    addLabel: 'Add Record',
    load: (r) => r.performance(),
    subtitleBuilder: (row) {
      final val = row['value'];
      final unit = row['unit'] ?? '';
      final status = row['verification_status'] ?? 'pending';
      return val != null ? '$val $unit • $status' : '$status';
    },
    onAdd: (ctx, repo) => _showAddDialog(ctx, repo),
    onDelete: (repo, row) => repo.deletePerformance('${row['public_id']}'),
  );

  Future<bool> _showAddDialog(BuildContext context, M5Repository repo) async {
    final formKey = GlobalKey<FormState>();
    final sportCtrl = TextEditingController(text: 'athletics');
    final metricCtrl = TextEditingController();
    final valueCtrl = TextEditingController();
    final unitCtrl = TextEditingController(text: 'sec');
    final notesCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Add Performance Record'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: sportCtrl,
                  decoration: const InputDecoration(labelText: 'Sport ID'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: metricCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Metric Key (e.g. sprint_100m)',
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Required';
                    if (!RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(v.trim())) {
                      return 'Use letters, numbers, _, ., -';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: valueCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(labelText: 'Value'),
                  validator: (v) => double.tryParse(v?.trim() ?? '') == null
                      ? 'Enter a number'
                      : null,
                ),
                TextFormField(
                  controller: unitCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Unit (e.g. sec, km/h, m)',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                TextFormField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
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
              await repo.addPerformance({
                'sport_id': sportCtrl.text.trim(),
                'metric_key': metricCtrl.text.trim(),
                'value': double.parse(valueCtrl.text.trim()),
                'unit': unitCtrl.text.trim(),
                'recorded_at': DateTime.now().toUtc().toIso8601String(),
                if (notesCtrl.text.trim().isNotEmpty)
                  'notes': notesCtrl.text.trim(),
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
