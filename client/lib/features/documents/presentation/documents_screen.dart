import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// Private athlete documents list. Download URLs must only be requested for the owner.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key, this.repository});
  final M5Repository? repository;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    title: 'My Documents',
    repository: repository,
    icon: Icons.description_outlined,
    emptyText: 'No documents uploaded yet.',
    load: (repo) => repo.documents(),
    subtitleBuilder: (row) =>
        '${row['content_type'] ?? 'document'} • ${row['status'] ?? ''}',
    onDelete: (repo, row) => repo.deleteDocument('${row['public_id']}'),
  );
}
