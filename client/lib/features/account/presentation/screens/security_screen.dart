import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../auth/presentation/screens/link_accounts_screen.dart';
import '../../../auth/presentation/screens/recovery_screen.dart';
import '../controllers/account_controller.dart';

/// ST03 — Security & Sign-in Methods (Phase A).
/// Reads GET /v1/me via [accountControllerProvider] and links to
/// Firebase-backed account linking (A08) and password recovery (A06).
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(accountControllerProvider.notifier).loadAccount();
    });
  }

  void _retry() => ref.read(accountControllerProvider.notifier).loadAccount();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountControllerProvider);
    final account = state.account;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Security'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: state.errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.security_outlined,
                      size: 44,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.gold,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : account == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : _SecurityBody(account: account),
    );
  }
}

class _SecurityBody extends StatelessWidget {
  const _SecurityBody({required this.account});

  final Map<String, dynamic> account;

  @override
  Widget build(BuildContext context) {
    final providers = (account['linked_providers'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();
    final emailMasked = account['email_masked']?.toString();
    final phoneMasked = account['phone_masked']?.toString();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Sign-in methods', style: AppTypography.h3),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(
                  Icons.email_outlined,
                  color: AppColors.gold,
                ),
                title: const Text('Email & Password'),
                subtitle: Text(emailMasked ?? 'Not linked'),
                trailing: Text(
                  providers.contains('password') || providers.contains('email')
                      ? 'Active'
                      : 'Off',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.deepAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              ListTile(
                leading: const Icon(
                  Icons.phone_outlined,
                  color: AppColors.gold,
                ),
                title: const Text('Phone verification'),
                subtitle: Text(phoneMasked ?? 'Not linked'),
                trailing: Text(
                  providers.contains('phone') ? 'Active' : 'Off',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.deepAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              ListTile(
                leading: const Icon(
                  Icons.g_mobiledata_rounded,
                  color: AppColors.gold,
                ),
                title: const Text('Google Sign-In'),
                trailing: Text(
                  providers.contains('google.com') ? 'Linked' : 'Not linked',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.deepAccent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text('Security actions', style: AppTypography.h3),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.link, color: AppColors.gold),
                title: const Text('Manage linked accounts'),
                subtitle: const Text('Connect or review Google, Email & Phone'),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LinkAccountsScreen()),
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              ListTile(
                leading: const Icon(Icons.lock_reset, color: AppColors.gold),
                title: const Text('Reset password'),
                subtitle: const Text(
                  'Send a password reset link to your email',
                ),
                trailing: const Icon(
                  Icons.arrow_forward_ios,
                  size: 14,
                  color: AppColors.textMuted,
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RecoveryScreen()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
