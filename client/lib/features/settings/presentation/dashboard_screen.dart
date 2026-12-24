import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/deeplink/deeplink_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/m2_settings_repository.dart';

/// D01 Dashboard: extended summary of performance, links, notifications,
/// exports, and support reports.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late Future<DashboardData> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(m2SettingsRepositoryProvider).fetchDashboard();
  }

  void _reload() {
    final next = ref.read(m2SettingsRepositoryProvider).fetchDashboard();
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: FutureBuilder<DashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final d = snapshot.data!;
          return RefreshIndicator(
            color: AppColors.gold,
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.l),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.displayName,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (d.sportszId.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          d.sportszId,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.l),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpacing.s,
                  crossAxisSpacing: AppSpacing.s,
                  childAspectRatio: 1.5,
                  children: [
                    _StatCard(
                      'Performance',
                      '${d.performanceTotal}',
                      () => DeeplinkRouter.open(context, '/performance'),
                    ),
                    _StatCard(
                      'Active coaches',
                      '${d.activeCoachLinks}',
                      () => DeeplinkRouter.open(context, '/coach-links'),
                    ),
                    _StatCard(
                      'Upcoming',
                      '${d.upcomingCount}',
                      () => DeeplinkRouter.open(context, '/events'),
                    ),
                    _StatCard(
                      'Unread alerts',
                      '${d.unreadNotifications}',
                      () => DeeplinkRouter.open(context, '/notifications'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.l),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Account & support',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text('Data exports: ${d.exportsCount}'),
                      Text('Open support reports: ${d.openReportsCount}'),
                      if (d.deletionPending) ...[
                        const SizedBox(height: AppSpacing.s),
                        Text(
                          'Account deletion scheduled: ${d.scheduledFor ?? 'pending'}',
                          style: const TextStyle(color: AppColors.error),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _StatCard(this.label, this.value, this.onTap);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      child: AppCard(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
