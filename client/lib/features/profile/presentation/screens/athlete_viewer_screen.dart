import 'package:flutter/material.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../connections/presentation/screens/connect_screen.dart';
import 'profile_edit_support.dart';

typedef AthleteViewerLoader = Future<Map<String, dynamic>> Function(String id);

/// E04 — Athlete Profile (Viewer) via `GET /v1/athletes/{sportsz_id}`.
/// Renders only the fields projected by the server.
class AthleteViewerScreen extends StatefulWidget {
  const AthleteViewerScreen({super.key, required this.sportszId, this.loader});

  final String sportszId;
  final AthleteViewerLoader? loader;

  @override
  State<AthleteViewerScreen> createState() => _AthleteViewerScreenState();
}

class _AthleteViewerScreenState extends State<AthleteViewerScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _profile;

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
                    '/athletes/${Uri.encodeComponent(widget.sportszId)}',
                  )
                  .then(
                    (r) => Map<String, dynamic>.from(
                      r.data?['data'] as Map? ?? const {},
                    ),
                  ));
      if (!mounted) return;
      setState(() {
        _profile = raw;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = profileRequestError(
          e,
          saving: false,
          fallback: 'Could not load athlete profile.',
        );
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile ?? const {};
    final name = p['full_name']?.toString() ?? 'Athlete';
    final bio = p['bio']?.toString();
    final city = p['city']?.toString();
    final id = p['sportsz_id']?.toString() ?? widget.sportszId;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(name),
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
                      Icons.person_off_outlined,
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
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTypography.h2),
                      const SizedBox(height: 4),
                      Text(
                        id,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.gold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (city != null && city.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(city, style: AppTypography.bodyMedium),
                      ],
                      if (bio != null && bio.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(bio, style: AppTypography.bodyMedium),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ConnectScreen(
                              targetUserId: id,
                              targetName: name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('Connect'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: Colors.white,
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
