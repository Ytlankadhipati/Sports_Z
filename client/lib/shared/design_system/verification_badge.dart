import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Verification states used across the app (matches the M5 state machine:
/// pending -> in_review -> verified | rejected | needs_info, verified -> revoked).
enum VerificationState { pending, inReview, verified, rejected, needsInfo, revoked }

extension VerificationStateX on VerificationState {
  static VerificationState fromApi(String? v) => switch (v) {
        'in_review' => VerificationState.inReview,
        'verified' => VerificationState.verified,
        'rejected' => VerificationState.rejected,
        'needs_info' => VerificationState.needsInfo,
        'revoked' => VerificationState.revoked,
        _ => VerificationState.pending,
      };

  String get label => switch (this) {
        VerificationState.pending => 'Pending',
        VerificationState.inReview => 'In review',
        VerificationState.verified => 'Verified',
        VerificationState.rejected => 'Rejected',
        VerificationState.needsInfo => 'Action required',
        VerificationState.revoked => 'Revoked',
      };

  IconData get icon => switch (this) {
        VerificationState.pending => Icons.schedule,
        VerificationState.inReview => Icons.hourglass_top,
        VerificationState.verified => Icons.verified,
        VerificationState.rejected => Icons.cancel_outlined,
        VerificationState.needsInfo => Icons.info_outline,
        VerificationState.revoked => Icons.block,
      };

  Color get color => switch (this) {
        VerificationState.pending => AppColors.warning,
        VerificationState.inReview => AppColors.info,
        VerificationState.verified => AppColors.success,
        VerificationState.rejected => AppColors.error,
        VerificationState.needsInfo => AppColors.warning,
        VerificationState.revoked => AppColors.textMuted,
      };
}

/// Always icon + text + colour (never colour alone).
class VerificationBadge extends StatelessWidget {
  final VerificationState state;
  const VerificationBadge(this.state, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = state.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(c.withAlpha(24), Colors.white),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withAlpha(90)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(state.icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(state.label, style: AppText.labelSmall.copyWith(color: c)),
      ]),
    );
  }
}
