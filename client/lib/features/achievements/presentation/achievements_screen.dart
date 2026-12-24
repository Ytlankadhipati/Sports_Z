import 'package:flutter/material.dart';

import '../../performance/data/m5_repository.dart';
import '../../performance/presentation/m5_records_screen.dart';

/// M5 achievement list. Uses the shared authenticated Dio client through M5Repository.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({
    super.key,
    this.repository,
    this.openAddOnStart = false,
  });
  final M5Repository? repository;
  final bool openAddOnStart;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'achievements',
    title: 'Achievements',
    repository: repository,
    openAddOnStart: openAddOnStart,
    load: (repo) => repo.achievements(),
  );
}
