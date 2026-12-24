import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../m3_completion/m3_completion_repository.dart';

/// AP01-AP05 Applications list and withdraw flow.
class ApplicationsScreen extends ConsumerStatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  ConsumerState<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends ConsumerState<ApplicationsScreen> {
  late Future<List<ApplicationItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(m3CompletionRepositoryProvider).listApplications();
  }

  void _reload() {
    final next = ref.read(m3CompletionRepositoryProvider).listApplications();
    setState(() => _future = next);
  }

  Future<void> _withdraw(ApplicationItem item) async {
    try {
      await ref
          .read(m3CompletionRepositoryProvider)
          .withdrawApplication(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Application withdrawn')));
      _reload();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not withdraw: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My applications')),
      body: FutureBuilder<List<ApplicationItem>>(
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
              title: 'No applications yet',
              message:
                  'Opportunities you apply for will appear here so you can track status.',
            );
          }
          return RefreshIndicator(
            color: AppColors.gold,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: [
                for (final item in items) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.opportunityTitle,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Text(item.status.toUpperCase()),
                          ],
                        ),
                        if (item.note != null && item.note!.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(item.note!),
                        ],
                        if (item.status != 'withdrawn') ...[
                          const SizedBox(height: AppSpacing.m),
                          AppButton(
                            'Withdraw',
                            variant: AppButtonVariant.secondary,
                            expand: false,
                            onPressed: () => _withdraw(item),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
