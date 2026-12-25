import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/deeplink/deeplink_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../shared/design_system/app_button.dart';
import '../../shared/widgets/state_views.dart';
import '../notifications/notifications_screen.dart';
import 'home_controller.dart';
import 'models/home_data.dart';
import 'widgets/add_sheet.dart';
import 'widgets/home_sections.dart';

/// H01 Home: structured sports-activity view (not a social feed).
/// Reads GET /me/home. One failed source never blanks the whole screen.
class AthleteHomeScreen extends ConsumerWidget {
  const AthleteHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(homeProvider);
    final controller = ref.read(homeProvider.notifier);

    return Scaffold(
      body: SafeArea(
        child: async.when(
          loading: () => const LoadingView(),
          error: (e, _) => ErrorView(error: e, onRetry: controller.refresh),
          data: (d) => RefreshIndicator(
            color: AppColors.gold,
            onRefresh: controller.refresh,
            child: _Content(data: d, onRetry: controller.refresh),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddSheet(context),
        backgroundColor: AppColors.gold,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final HomeData data;
  final VoidCallback onRetry;
  const _Content({required this.data, required this.onRetry});

  void _open(BuildContext c, String link) => DeeplinkRouter.open(c, link);

  @override
  Widget build(BuildContext context) {
    final perf = data.recentPerformance;
    final upcoming = data.upcoming;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.l,
        AppSpacing.s,
        AppSpacing.l,
        96,
      ),
      children: [
        HomeHeader(
          profile: data.profile,
          unread: data.unreadNotifications,
          onBell: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
          onSettings: () => Navigator.of(context).pushNamed('/settings'),
        ),
        const SizedBox(height: AppSpacing.l),

        if (data.profile != null)
          SportszIdCard(data.profile!)
        else
          SectionUnavailable(title: 'your SportsZ ID', onRetry: onRetry),
        const SizedBox(height: AppSpacing.m),

        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.bar_chart,
                value: '${data.performanceTotal ?? '–'}',
                label: 'Performance records',
                onTap: () => _open(context, '/performance'),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: StatTile(
                icon: Icons.groups_outlined,
                value: '${data.activeCoachLinks ?? '–'}',
                label: 'Coach links',
                onTap: () => _open(context, '/coach-links'),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: StatTile(
                icon: Icons.event_outlined,
                value: '${upcoming?.length ?? '–'}',
                label: 'Upcoming',
                onTap: () => _open(context, '/events'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xxl),

        SectionTitle(
          'Recent performance',
          actionLabel: 'View all',
          onAction: () => _open(context, '/performance'),
        ),
        const SizedBox(height: AppSpacing.s),
        if (perf == null)
          SectionUnavailable(title: 'performance', onRetry: onRetry)
        else if (perf.isEmpty)
          _EmptyBlock(
            title: 'No performance records yet',
            message:
                'Add your first result to start building your sports record.',
            actionLabel: 'Add performance',
            onAction: () => _open(context, '/performance/new'),
          )
        else
          ..._spaced(perf.take(3).map(PerformanceRow.new)),
        const SizedBox(height: AppSpacing.xxl),

        SectionTitle(
          'Events & opportunities',
          actionLabel: 'View all',
          onAction: () => _open(context, '/events'),
        ),
        const SizedBox(height: AppSpacing.s),
        if (upcoming == null)
          SectionUnavailable(
            title: 'events and opportunities',
            onRetry: onRetry,
          )
        else if (upcoming.isEmpty)
          const _EmptyBlock(
            title: 'Nothing coming up',
            message: 'Events and opportunities that match you will show here.',
          )
        else
          ..._spaced(upcoming.take(3).map(UpcomingRow.new)),
        const SizedBox(height: AppSpacing.xxl),

        const SectionTitle('Quick access'),
        const SizedBox(height: AppSpacing.s),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.s,
          crossAxisSpacing: AppSpacing.s,
          childAspectRatio: 2.8,
          children: [
            _QuickLinkTile(
              icon: Icons.dashboard_outlined,
              label: 'Dashboard',
              onTap: () => _open(context, '/dashboard'),
            ),
            _QuickLinkTile(
              icon: Icons.search,
              label: 'Explore',
              onTap: () => _open(context, '/explore'),
            ),
            _QuickLinkTile(
              icon: Icons.assignment_outlined,
              label: 'Applications',
              onTap: () => _open(context, '/applications'),
            ),
            _QuickLinkTile(
              icon: Icons.workspace_premium_outlined,
              label: 'Recognition',
              onTap: () => _open(context, '/recognition'),
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _spaced(Iterable<Widget> items) => [
    for (final w in items) ...[w, const SizedBox(height: AppSpacing.s)],
  ];
}

class _QuickLinkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickLinkTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: AppRadius.cardAll,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: AppRadius.cardAll,
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.gold, size: 20),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    ),
  );
}

class _EmptyBlock extends StatelessWidget {
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _EmptyBlock({
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.xxl),
    decoration: BoxDecoration(
      color: AppColors.backgroundSecondary,
      borderRadius: AppRadius.cardAll,
    ),
    child: Column(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (actionLabel != null) ...[
          const SizedBox(height: AppSpacing.l),
          AppButton(
            actionLabel!,
            variant: AppButtonVariant.secondary,
            expand: false,
            onPressed: onAction,
          ),
        ],
      ],
    ),
  );
}
