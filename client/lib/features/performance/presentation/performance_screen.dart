import 'package:flutter/material.dart';

import '../data/m5_repository.dart';
import 'm5_records_screen.dart';

class PerformanceScreen extends StatelessWidget {
  const PerformanceScreen({
    super.key,
    this.repository,
    this.openAddOnStart = false,
  });
  final M5Repository? repository;
  final bool openAddOnStart;

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'performance',
    title: 'My Performance',
    repository: repository,
    openAddOnStart: openAddOnStart,
    load: (r) => r.performance(),
  );
}
