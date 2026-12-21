import 'package:brewflow/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home shows the app bar and refresh control', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Home()));
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    await tester.pump(const Duration(seconds: 11));
  });
}
