import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:sports_z/features/performance/data/m5_repository.dart';
import 'package:sports_z/features/performance/presentation/m5_records_screen.dart';

void main() {
  final repo=M5Repository(dio:Dio());
  testWidgets('empty records show add action and no fake data',(tester)async{
    await tester.pumpWidget(MaterialApp(home:M5RecordsScreen(title:'Performance',kind:'performance',repository:repo,load:(_)async=>[])));
    await tester.pumpAndSettle();
    expect(find.text('Nothing here yet. Use the add button.'),findsOneWidget);
    expect(find.text('Add'),findsOneWidget);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Metric key'),findsOneWidget);
  });
  testWidgets('media list renders data and upload screen is accessible',(tester)async{
    await tester.pumpWidget(MaterialApp(home:M5RecordsScreen(title:'Media',kind:'media',repository:repo,load:(_)async=>[{'public_id':'m1','filename':'test.png','status':'ready'}])));
    await tester.pumpAndSettle();
    expect(find.text('test.png'),findsOneWidget);
    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    expect(find.text('P18 · Upload media'),findsOneWidget);
    expect(find.text('Choose file'),findsOneWidget);
  });
}
