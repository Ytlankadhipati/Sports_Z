import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/verification_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../connections/presentation/screens/connect_screen.dart';
import '../data/directory_repository.dart';

/// E06 Recruiter detail (viewer) screen with M4 C01 Connect button when allowed.
class RecruiterDetailScreen extends ConsumerStatefulWidget {
  final String publicId;
  const RecruiterDetailScreen({super.key, required this.publicId});

  @override
  ConsumerState<RecruiterDetailScreen> createState() =>
      _RecruiterDetailScreenState();
}

class _RecruiterDetailScreenState extends ConsumerState<RecruiterDetailScreen> {
  late Future<RecruiterProfileItem> _future;

  @override
  void initState() {
    super.initState();
    _future = ref
        .read(directoryRepositoryProvider)
        .getRecruiter(widget.publicId);
  }

  void _reload() {
    final next = ref
        .read(directoryRepositoryProvider)
        .getRecruiter(widget.publicId);
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recruiter profile')),
      body: FutureBuilder<RecruiterProfileItem>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final r = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.fullName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (r.title != null && r.title!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(r.title!),
                    ],
                    if (r.organization != null &&
                        r.organization!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        r.organization!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s),
                    VerificationBadge(r.verification),
                    if (r.bio != null && r.bio!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.m),
                      Text(r.bio!),
                    ],
                    if (r.activeRoles.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.m),
                      Text(
                        'Active roles',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final role in r.activeRoles) Text('• $role'),
                    ],
                    if (r.canConnect && r.userId != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        'Connect',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ConnectScreen(
                              targetUserId: r.userId,
                              targetName: r.fullName,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
