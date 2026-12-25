import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/deeplink/deeplink_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../m3_completion/m3_completion_repository.dart';

/// E01-E07 Explore & Search screen.
class ExploreSearchScreen extends ConsumerStatefulWidget {
  const ExploreSearchScreen({super.key});

  @override
  ConsumerState<ExploreSearchScreen> createState() =>
      _ExploreSearchScreenState();
}

class _ExploreSearchScreenState extends ConsumerState<ExploreSearchScreen> {
  final _searchCtrl = TextEditingController();
  String _type = 'all';
  late Future<List<ExploreSearchResult>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(m3CompletionRepositoryProvider).searchExplore();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _runSearch() {
    final next = ref
        .read(m3CompletionRepositoryProvider)
        .searchExplore(query: _searchCtrl.text.trim(), type: _type);
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Explore')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.l,
              AppSpacing.m,
              AppSpacing.l,
              AppSpacing.s,
            ),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _runSearch(),
              decoration: InputDecoration(
                hintText: 'Search events and opportunities',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _runSearch,
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Row(
              children: [
                for (final entry in const [
                  ('all', 'All'),
                  ('event', 'Events'),
                  ('opportunity', 'Opportunities'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.s),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected: _type == entry.$1,
                      selectedColor: AppColors.gold.withValues(alpha: 0.2),
                      onSelected: (_) {
                        setState(() => _type = entry.$1);
                        _runSearch();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => DeeplinkRouter.open(context, '/coaches'),
                    icon: const Icon(Icons.sports, color: AppColors.gold),
                    label: const Text('Coaches'),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        DeeplinkRouter.open(context, '/recruiters'),
                    icon: const Icon(
                      Icons.business_center_outlined,
                      color: AppColors.gold,
                    ),
                    label: const Text('Recruiters'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Expanded(
            child: FutureBuilder<List<ExploreSearchResult>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(error: snapshot.error!, onRetry: _runSearch);
                }
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const EmptyView(
                    title: 'No results found',
                    message: 'Try a different keyword or filter.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    for (final item in items) ...[
                      InkWell(
                        onTap: () => DeeplinkRouter.open(
                          context,
                          item.type == 'event' ? '/events' : '/opportunities',
                        ),
                        child: AppCard(
                          child: Row(
                            children: [
                              Icon(
                                item.type == 'event'
                                    ? Icons.event_outlined
                                    : Icons.work_outline,
                                color: AppColors.gold,
                              ),
                              const SizedBox(width: AppSpacing.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    if (item.subtitle.isNotEmpty)
                                      Text(
                                        item.subtitle,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
