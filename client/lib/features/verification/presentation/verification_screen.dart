import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// Athlete verification request history and status list.
class VerificationScreen extends StatelessWidget {
  const VerificationScreen({super.key, this.repository});
  final M5Repository? repository;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'verification',
    title: 'Verification Centre',
    repository: repository,
    load: (repo) => repo.verification(),
  );
}
