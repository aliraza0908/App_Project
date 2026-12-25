import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/core/router.dart';
import 'package:talaash_app/main.dart';

void main() {
  test('All 60 screen routes exist and have unique names', () {
    expect(Nav.entries.length, 60);
    expect(Nav.entries.map((item) => item.path).toSet().length, 60);
    expect(Nav.entries.where((item) => item.role == 'auth').length, 8);
    expect(Nav.entries.where((item) => item.role == 'student').length, 27);
    expect(Nav.entries.where((item) => item.role == 'client').length, 16);
    expect(Nav.entries.where((item) => item.role == 'admin').length, 9);
  });

  testWidgets('Launches its branded splash screen instead of Flutter Demo', (tester) async {
    await tester.pumpWidget(const TalaashApp());
    expect(find.text('talaash'), findsOneWidget);
    expect(find.textContaining('Find your next opportunity'), findsWidgets);
    expect(find.byIcon(Icons.search_rounded), findsWidgets);
    expect(find.text('Flutter Demo Home Page'), findsNothing);
  });
}
