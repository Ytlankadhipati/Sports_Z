import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// Athlete's evidence/media list. Upload and moderation endpoints are in M5Repository/API.
class MediaGalleryScreen extends StatelessWidget {
  const MediaGalleryScreen({
    super.key,
    this.repository,
    this.openAddOnStart = false,
  });
  final M5Repository? repository;
  final bool openAddOnStart;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'media',
    title: 'Media & Evidence',
    repository: repository,
    openAddOnStart: openAddOnStart,
    load: (repo) => repo.media(),
  );
}
