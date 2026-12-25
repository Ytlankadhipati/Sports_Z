import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/verification_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/directory_repository.dart';
import 'recruiter_detail_screen.dart';

/// E06 list: browse discoverable recruiters.
class RecruitersListScreen extends ConsumerStatefulWidget {
  const RecruitersListScreen({super.key});

  @override
  ConsumerState<RecruitersListScreen> createState() =>
      _RecruitersListScreenState();
}

class _RecruitersListScreenState extends ConsumerState<RecruitersListScreen> {
  final _searchCtrl = TextEditingController();
  bool _verifiedOnly = false;
  late Future<List<RecruiterProfileItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(directoryRepositoryProvider).listRecruiters();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() {
    final next = ref
        .read(directoryRepositoryProvider)
        .listRecruiters(
          query: _searchCtrl.text.trim(),
          verifiedOnly: _verifiedOnly,
        );
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recruiters')),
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
                hintText: 'Search recruiters by name, org, or sport',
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
            child: FutureBuilder<List<RecruiterProfileItem>>(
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
                    title: 'No recruiters found',
                    message: 'Try adjusting your search or filter.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.l),
                  children: [
                    for (final r in items) ...[
                      InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                RecruiterDetailScreen(publicId: r.publicId),
                          ),
                        ),
                        child: AppCard(
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: AppColors.backgroundSecondary,
                                child: Icon(
                                  Icons.business_center_outlined,
                                  color: AppColors.gold,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.m),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      r.fullName,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    if (r.organization != null ||
                                        r.city != null)
                                      Text(
                                        [
                                          if (r.organization != null)
                                            r.organization!,
                                          if (r.city != null) r.city!,
                                        ].join(' · '),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    const SizedBox(height: AppSpacing.xs),
                                    VerificationBadge(r.verification),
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
