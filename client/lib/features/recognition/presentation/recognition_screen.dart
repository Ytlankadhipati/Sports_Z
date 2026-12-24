import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../m3_completion/m3_completion_repository.dart';

/// P24-P28 Recognition screen: list awards, badges, rankings, and add entries.
class RecognitionScreen extends ConsumerStatefulWidget {
  const RecognitionScreen({super.key});

  @override
  ConsumerState<RecognitionScreen> createState() => _RecognitionScreenState();
}

class _RecognitionScreenState extends ConsumerState<RecognitionScreen> {
  late Future<List<RecognitionItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(m3CompletionRepositoryProvider).listRecognition();
  }

  void _reload() {
    final next = ref.read(m3CompletionRepositoryProvider).listRecognition();
    setState(() => _future = next);
  }

  Future<void> _openAddDialog() async {
    final added = await showDialog<bool>(
      context: context,
      builder: (_) => _AddRecognitionDialog(
        repo: ref.read(m3CompletionRepositoryProvider),
      ),
    );
    if (added == true) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recognition')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddDialog,
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: FutureBuilder<List<RecognitionItem>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const EmptyView(
              title: 'No recognition yet',
              message: 'Add awards, badges, selections, or rankings here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              for (final item in items) ...[
                AppCard(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.workspace_premium_outlined,
                        color: AppColors.gold,
                      ),
                      const SizedBox(width: AppSpacing.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              [
                                item.category.toUpperCase(),
                                if (item.issuer != null &&
                                    item.issuer!.isNotEmpty)
                                  item.issuer!,
                              ].join(' · '),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.s),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _AddRecognitionDialog extends StatefulWidget {
  final M3CompletionRepository repo;
  const _AddRecognitionDialog({required this.repo});

  @override
  State<_AddRecognitionDialog> createState() => _AddRecognitionDialogState();
}

class _AddRecognitionDialogState extends State<_AddRecognitionDialog> {
  final _titleCtrl = TextEditingController();
  final _issuerCtrl = TextEditingController();
  String _category = 'award';
  bool _saving = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _issuerCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.length < 2) return;
    setState(() => _saving = true);
    try {
      await widget.repo.addRecognition(
        title: title,
        category: _category,
        issuer: _issuerCtrl.text.trim().isEmpty
            ? null
            : _issuerCtrl.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add recognition'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleCtrl,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: AppSpacing.s),
          TextField(
            controller: _issuerCtrl,
            decoration: const InputDecoration(labelText: 'Issuer (optional)'),
          ),
          const SizedBox(height: AppSpacing.s),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Category'),
            items: const [
              DropdownMenuItem(value: 'award', child: Text('Award')),
              DropdownMenuItem(value: 'badge', child: Text('Badge')),
              DropdownMenuItem(value: 'ranking', child: Text('Ranking')),
              DropdownMenuItem(value: 'selection', child: Text('Selection')),
              DropdownMenuItem(
                value: 'certificate',
                child: Text('Certificate'),
              ),
            ],
            onChanged: (v) => setState(() => _category = v ?? 'award'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
