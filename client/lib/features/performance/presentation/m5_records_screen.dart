import 'package:flutter/material.dart';

import '../../../shared/theme/app_theme.dart';
import '../data/m5_repository.dart';

/// Shared list shell used by M5's record, evidence and verification hubs.
class M5RecordsScreen extends StatefulWidget {
  const M5RecordsScreen({
    super.key,
    required this.title,
    required this.load,
    this.repository,
    this.icon = Icons.sports,
    this.emptyText = 'Nothing here yet. Add your first record.',
    this.addLabel,
    this.openAddOnStart = false,
    this.onAdd,
    this.onDelete,
    this.subtitleBuilder,
    this.trailingBuilder,
  });

  final String title;
  final Future<List<dynamic>> Function(M5Repository repository) load;
  final M5Repository? repository;
  final IconData icon;
  final String emptyText;
  final String? addLabel;
  final bool openAddOnStart;
  final Future<bool> Function(BuildContext context, M5Repository repository)?
  onAdd;
  final Future<void> Function(
    M5Repository repository,
    Map<String, dynamic> item,
  )?
  onDelete;
  final String Function(Map<String, dynamic> item)? subtitleBuilder;
  final Widget? Function(
    BuildContext context,
    M5Repository repository,
    Map<String, dynamic> item,
    VoidCallback refresh,
  )?
  trailingBuilder;

  @override
  State<M5RecordsScreen> createState() => _M5RecordsScreenState();
}

class _M5RecordsScreenState extends State<M5RecordsScreen> {
  late final M5Repository repo;
  late Future<List<dynamic>> future;

  @override
  void initState() {
    super.initState();
    repo = widget.repository ?? M5Repository();
    future = widget.load(repo);
    if (widget.openAddOnStart && widget.onAdd != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _handleAdd();
      });
    }
  }

  Future<void> refresh() async {
    final next = widget.load(repo);
    setState(() {
      future = next;
    });
    await next;
  }

  Future<void> _handleAdd() async {
    final onAdd = widget.onAdd;
    if (onAdd == null) return;
    final created = await onAdd(context, repo);
    if (created && mounted) {
      await refresh();
    }
  }

  Future<void> _handleDelete(Map<String, dynamic> row) async {
    final onDelete = widget.onDelete;
    if (onDelete == null) return;
    try {
      await onDelete(repo, row);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Deleted successfully')));
        await refresh();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.secondaryBackground,
    appBar: AppBar(
      title: Text(widget.title),
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
    ),
    floatingActionButton: widget.onAdd != null
        ? FloatingActionButton.extended(
            onPressed: _handleAdd,
            backgroundColor: AppColors.gold,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: Text(widget.addLabel ?? 'Add'),
          )
        : null,
    body: FutureBuilder<List<dynamic>>(
      future: future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.gold),
          );
        }
        if (snap.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppColors.error,
                  size: 32,
                ),
                const SizedBox(height: 8),
                const Text('Could not load data.'),
                TextButton(onPressed: refresh, child: const Text('Retry')),
              ],
            ),
          );
        }
        final rows = snap.data ?? [];
        if (rows.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(widget.emptyText, textAlign: TextAlign.center),
            ),
          );
        }
        return RefreshIndicator(
          color: AppColors.gold,
          onRefresh: refresh,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final row = Map<String, dynamic>.from(rows[index] as Map);
              final title =
                  row['title'] ??
                  row['metric_key'] ??
                  row['filename'] ??
                  row['domain'] ??
                  'Record';
              final subtitle =
                  widget.subtitleBuilder?.call(row) ??
                  '${row['verification_status'] ?? row['status'] ?? row['recorded_at'] ?? ''}';
              final customTrailing = widget.trailingBuilder?.call(
                context,
                repo,
                row,
                () => refresh(),
              );
              return Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lightGold,
                    child: Icon(widget.icon, color: AppColors.gold),
                  ),
                  title: Text('$title'),
                  subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                  trailing:
                      customTrailing ??
                      (widget.onDelete != null && row['public_id'] != null
                          ? IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.textSecondary,
                              ),
                              tooltip: 'Delete',
                              onPressed: () => _handleDelete(row),
                            )
                          : null),
                ),
              );
            },
          ),
        );
      },
    ),
  );
}
