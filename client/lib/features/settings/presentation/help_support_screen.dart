import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/design_system/app_button.dart';
import '../../../shared/design_system/app_card.dart';
import '../../../shared/design_system/settings_row.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/m2_settings_repository.dart';

const _faqs = <(String, String)>[
  (
    'How does SportsZ verification work?',
    'Upload performance evidence or documents from the Upload tab, then request verification from the record detail page.',
  ),
  (
    'How do I share my SportsZ ID?',
    'Open your profile and tap View SportsZ ID to display your QR code or shareable ID.',
  ),
  (
    'Can I cancel account deletion?',
    'Yes. Account deletion has a 30-day grace period during which you can cancel from Settings > Delete account.',
  ),
  (
    'How do I export my data?',
    'Go to Settings > Data & account and tap Request data export.',
  ),
];

/// HS01 Help & Support hub linking HS02–HS07.
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            child: Column(
              children: [
                SettingsRow(
                  icon: Icons.quiz_outlined,
                  title: 'FAQs',
                  subtitle: 'Common questions and answers',
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const FaqScreen())),
                ),
                const Divider(),
                SettingsRow(
                  icon: Icons.bug_report_outlined,
                  title: 'Report a problem',
                  subtitle: 'Bugs, abuse, or account issues',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ReportProblemScreen(),
                    ),
                  ),
                ),
                const Divider(),
                SettingsRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'My reports',
                  subtitle: 'Track submitted reports',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyReportsScreen()),
                  ),
                ),
                const Divider(),
                SettingsRow(
                  icon: Icons.shield_outlined,
                  title: 'Safety & policies',
                  subtitle: 'Community guidelines and privacy',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SafetyPoliciesScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// HS02 / HS03 FAQ list & expandable detail.
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FAQs')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          for (final faq in _faqs) ...[
            AppCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                title: Text(faq.$1),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.l,
                  0,
                  AppSpacing.l,
                  AppSpacing.l,
                ),
                children: [Text(faq.$2)],
              ),
            ),
            const SizedBox(height: AppSpacing.s),
          ],
        ],
      ),
    );
  }
}

/// HS04 Report a problem form.
class ReportProblemScreen extends ConsumerStatefulWidget {
  const ReportProblemScreen({super.key});

  @override
  ConsumerState<ReportProblemScreen> createState() =>
      _ReportProblemScreenState();
}

class _ReportProblemScreenState extends ConsumerState<ReportProblemScreen> {
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'bug';
  bool _submitting = false;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final subject = _subjectCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    if (subject.length < 3 || desc.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a short subject and description'),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(m2SettingsRepositoryProvider)
          .submitReport(category: _category, subject: subject, description: desc);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Report submitted')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Submit failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report a problem')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'bug', child: Text('Bug')),
              DropdownMenuItem(value: 'abuse', child: Text('Abuse / Safety')),
              DropdownMenuItem(value: 'account', child: Text('Account')),
              DropdownMenuItem(
                value: 'verification',
                child: Text('Verification'),
              ),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _category = v ?? 'bug'),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            controller: _subjectCtrl,
            decoration: const InputDecoration(
              labelText: 'Subject',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            controller: _descCtrl,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            _submitting ? 'Submitting...' : 'Submit report',
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// HS05 / HS06 My reports list and detail view.
class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  late Future<List<SupportReportItem>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(m2SettingsRepositoryProvider).listReports();
  }

  void _reload() {
    final next = ref.read(m2SettingsRepositoryProvider).listReports();
    setState(() => _future = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My reports')),
      body: FutureBuilder<List<SupportReportItem>>(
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
              title: 'No reports submitted',
              message: 'Reports you submit will appear here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.l),
            children: [
              for (final item in items) ...[
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ReportDetailScreen(report: item),
                    ),
                  ),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                item.subject,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Text(item.status.toUpperCase()),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          item.category.toUpperCase(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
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
    );
  }
}

class ReportDetailScreen extends StatelessWidget {
  final SupportReportItem report;
  const ReportDetailScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Report details')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.subject,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.s),
                Text('Category: ${report.category}'),
                Text('Status: ${report.status}'),
                if (report.createdAt != null)
                  Text('Created: ${report.createdAt}'),
                const SizedBox(height: AppSpacing.m),
                Text(report.description),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// HS07 Safety & policies.
class SafetyPoliciesScreen extends StatelessWidget {
  const SafetyPoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Safety & policies')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.l),
        children: const [
          AppCard(
            child: Text(
              'SportsZ protects athlete data and enforces server-side privacy controls. Never share passwords or verification documents outside the app. Use Report a problem for suspicious activity or policy concerns.',
            ),
          ),
        ],
      ),
    );
  }
}
