import 'package:flutter/material.dart';
import 'm5_records_screen.dart';

class PerformanceScreen extends StatelessWidget {
  const PerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) => M5RecordsScreen(
    kind: 'performance',
    title: 'My Performance',
    load: (r) => r.performance(),
  );
}
