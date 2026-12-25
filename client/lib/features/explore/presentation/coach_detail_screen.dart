import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/verification_badge.dart';
import '../../../shared/widgets/state_views.dart';
import '../../connections/presentation/screens/connect_screen.dart';
import '../data/directory_repository.dart';

/// E05 Coach detail (viewer) screen with M4 C01 Connect button when allowed.
class CoachDetailScreen extends ConsumerStatefulWidget {
  final String publicId;
  const CoachDetailScreen({super.key, required this.publicId});

  @override
  ConsumerState<CoachDetailScreen> createState() => _CoachDetailScreenState();
}

class _CoachDetailScreenState extends ConsumerState<CoachDetailScreen> {
  late Future<CoachProfileItem> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(directoryRepositoryProvider).getCoach(widget.publicId);
  }

  void _reload() {
    final next = ref
        .read(directoryRepositoryProvider)
        .getCoach(widget.publicId);
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Coach profile')),
      body: FutureBuilder<CoachProfileItem>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error!, onRetry: _reload);
          }
          final c = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.fullName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (c.title != null && c.title!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(c.title!),
                    ],
                    if (c.organization != null &&
                        c.organization!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        c.organization!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s),
                    VerificationBadge(c.verification),
                    if (c.experienceYears != null) ...[
                      const SizedBox(height: AppSpacing.m),
                      Text('Experience: ${c.experienceYears} years'),
                    ],
                    if (c.bio != null && c.bio!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.m),
                      Text(c.bio!),
                    ],
                    if (c.certifications.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.m),
                      Text(
                        'Certifications',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final cert in c.certifications) Text('• $cert'),
                    ],
                    if (c.canConnect && c.userId != null) ...[
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        'Connect',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ConnectScreen(
                              targetUserId: c.userId,
                              targetName: c.fullName,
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
