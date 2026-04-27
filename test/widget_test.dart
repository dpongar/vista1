import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:vista1/main.dart';

void main() {
  testWidgets('construye la app', (WidgetTester tester) async {
    await tester.pumpWidget(
      const VigilAiApp(
        home: Scaffold(body: Text('Vista de prueba')),
      ),
    );

    expect(find.text('Vista de prueba'), findsOneWidget);
  });
}
