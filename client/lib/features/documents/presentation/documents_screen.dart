import 'package:flutter/material.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// Private athlete documents list. Download URLs must only be requested for the owner.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});
  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'documents',
    title: 'My Documents', load: (repo) => repo.documents());
}
