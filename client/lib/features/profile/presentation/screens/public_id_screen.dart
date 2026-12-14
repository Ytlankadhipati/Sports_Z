import 'package:flutter/material.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../shared/theme/app_theme.dart';
import 'profile_edit_support.dart';

typedef PublicIdLoader = Future<Map<String, dynamic>> Function(String id);

/// I04 — Public SportsZ ID Page (`GET /v1/id/{sportsz_id}`).
/// Displays only the server-whitelisted public fields.
class PublicIdScreen extends StatefulWidget {
  const PublicIdScreen({super.key, required this.sportszId, this.loader});

  final String sportszId;
  final PublicIdLoader? loader;

  @override
  State<PublicIdScreen> createState() => _PublicIdScreenState();
}

class _PublicIdScreenState extends State<PublicIdScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final raw =
          await (widget.loader?.call(widget.sportszId) ??
              DioClient.instance.dio
                  .get<Map<String, dynamic>>(
                    '/id/${Uri.encodeComponent(widget.sportszId)}',
                  )
                  .then(
                    (r) => Map<String, dynamic>.from(
                      r.data?['data'] as Map? ?? const {},
                    ),
                  ));
      if (!mounted) return;
      setState(() {
        _data = raw;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = profileRequestError(
          e,
          saving: false,
          fallback: 'Could not load public SportsZ ID page.',
        );
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Public SportsZ ID'),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.badge_outlined,
                      size: 44,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _load,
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
          : _PublicIdCard(data: _data ?? const {}, sportszId: widget.sportszId),
    );
  }
}

class _PublicIdCard extends StatelessWidget {
  const _PublicIdCard({required this.data, required this.sportszId});

  final Map<String, dynamic> data;
  final String sportszId;

  @override
  Widget build(BuildContext context) {
    final name = data['full_name']?.toString() ?? 'SportsZ Athlete';
    final photoUrl = data['photo_url']?.toString();
    final primarySport = data['primary_sport']?.toString();
    final playingRole = data['playing_role']?.toString();
    final id = data['sportsz_id']?.toString() ?? sportszId;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.darkBackground,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.gold.withValues(alpha: 0.45),
              width: 1.4,
            ),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppColors.lightGold,
                backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                    ? NetworkImage(photoUrl)
                    : null,
                child: photoUrl == null || photoUrl.isEmpty
                    ? const Icon(Icons.person, size: 40, color: AppColors.gold)
                    : null,
              ),
              const SizedBox(height: 16),
              Text(
                name,
                style: AppTypography.h2.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                id,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.gold,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              if (primarySport != null && primarySport.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  primarySport,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.darkSubtleText,
                  ),
                ),
              ],
              if (playingRole != null && playingRole.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  playingRole,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.darkSubtleText,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
