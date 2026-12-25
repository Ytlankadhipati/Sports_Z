import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/verification_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/directory_repository.dart';
import 'coach_detail_screen.dart';

/// E05 list: browse discoverable coaches.
class CoachesListScreen extends ConsumerStatefulWidget {
  const CoachesListScreen({super.key});

  @override
  ConsumerState<CoachesListScreen> createState() => _CoachesListScreenState();
}

class _CoachesListScreenState extends ConsumerState<CoachesListScreen> {
  final _searchCtrl = TextEditingController();
  bool _verifiedOnly = false;
  late Future<List<CoachProfileItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(directoryRepositoryProvider).listCoaches();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    final next = ref
        .read(directoryRepositoryProvider)
        .listCoaches(
          query: _searchCtrl.text.trim(),
          verifiedOnly: _verifiedOnly,
        );
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coaches')),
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
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Search coaches by name, sport, or city',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _reload,
                ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilterChip(
                label: const Text('Verified only'),
                selected: _verifiedOnly,
                selectedColor: AppColors.gold.withValues(alpha: 0.2),
                onSelected: (v) {
                  setState(() => _verifiedOnly = v);
                  _reload();
                },
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Expanded(
            child: FutureBuilder<List<CoachProfileItem>>(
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
                    title: 'No coaches found',
                    message: 'Try adjusting your search or filter.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    for (final c in items) ...[
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                CoachDetailScreen(publicId: c.publicId),
                          ),
                        ),
                        child: AppCard(
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppColors.backgroundSecondary,
                                child: Icon(
                                  Icons.sports,
                                  color: AppColors.gold,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.fullName,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    if (c.organization != null ||
                                        c.city != null)
                                      Text(
                                        [
                                          if (c.organization != null)
                                            c.organization!,
                                          if (c.city != null) c.city!,
                                        ].join(' · '),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    const SizedBox(height: AppSpacing.xs),
                                    VerificationBadge(c.verification),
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
