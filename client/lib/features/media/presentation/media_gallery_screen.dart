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
    title: 'Media & Evidence',
    repository: repository,
    icon: Icons.videocam_outlined,
    emptyText: 'No media or evidence uploaded yet.',
    addLabel: 'Upload Media',
    openAddOnStart: openAddOnStart,
    load: (repo) => repo.media(),
    subtitleBuilder: (row) =>
        '${row['content_type'] ?? 'media'} • ${row['status'] ?? ''}',
    onAdd: (ctx, repo) => _showUploadDialog(ctx),
    onDelete: (repo, row) => repo.deleteMedia('${row['public_id']}'),
  );

  Future<bool> _showUploadDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Upload Media'),
        content: const Text(
          'Select a photo or video from your device to attach as evidence.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    return false;
  }
}
