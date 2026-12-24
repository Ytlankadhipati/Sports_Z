import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/m2_settings_repository.dart';

/// ST05 Data & account: request and view personal data exports.
class DataAccountScreen extends ConsumerStatefulWidget {
  const DataAccountScreen({super.key});

  @override
  ConsumerState<DataAccountScreen> createState() => _DataAccountScreenState();
}

class _DataAccountScreenState extends ConsumerState<DataAccountScreen> {
  List<DataExportItem>? _items;
  Object? _error;
  bool _loading = true;
  bool _requesting = false;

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
      final list = await ref.read(m2SettingsRepositoryProvider).listExports();
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _requestExport() async {
    if (_requesting) return;
    setState(() => _requesting = true);
    try {
      await ref.read(m2SettingsRepositoryProvider).requestExport();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Data export requested')));
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => _requesting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data & account')),
      body: _loading
          ? const LoadingView()
          : _error != null
          ? ErrorView(error: _error!, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Export your data',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Request a copy of your profile, sports records, and account activity.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.l),
                      AppButton(
                        _requesting ? 'Requesting...' : 'Request data export',
                        onPressed: _requesting ? null : _requestExport,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Recent requests',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.s),
                if (_items == null || _items!.isEmpty)
                  const EmptyView(
                    title: 'No exports yet',
                    message: 'Your export requests will appear here.',
                  )
                else
                  for (final item in _items!) ...[
                    AppCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Export ${item.id.length > 8 ? item.id.substring(0, 8) : item.id}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (item.createdAt != null)
                                  Text(
                                    item.createdAt!,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          Text(item.status.toUpperCase()),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s),
                  ],
              ],
            ),
    );
  }
}
