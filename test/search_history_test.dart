import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phm1/task1/search_history_service.dart';
import 'package:phm1/task1/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('SearchHistoryService', () {
    test('додає на початок і ігнорує порожні рядки', () async {
      final s = await SearchHistoryService.create();
      await s.add('flutter');
      await s.add('dart');
      await s.add('   ');
      await s.add('');
      expect(s.getAll(), ['dart', 'flutter']);
    });

    test('повторний запит піднімається вгору без дубліката', () async {
      final s = await SearchHistoryService.create();
      await s.add('a');
      await s.add('b');
      await s.add('c');
      await s.add('a');
      expect(s.getAll(), ['a', 'c', 'b']);
    });

    test('зберігає не більше 10 запитів', () async {
      final s = await SearchHistoryService.create();
      for (var i = 1; i <= 12; i++) {
        await s.add('q$i');
      }
      expect(s.getAll().length, 10);
      expect(s.getAll().first, 'q12');
      expect(s.getAll().last, 'q3');
    });

    test('remove і clear', () async {
      final s = await SearchHistoryService.create();
      await s.add('a');
      await s.add('b');
      await s.remove('a');
      expect(s.getAll(), ['b']);
      await s.clear();
      expect(s.getAll(), isEmpty);
    });

    test('історія зберігається між екземплярами (перезапуск)', () async {
      await (await SearchHistoryService.create()).add('saved');
      final again = await SearchHistoryService.create();
      expect(again.getAll(), ['saved']);
    });
  });

  testWidgets('введений запит з\'являється в історії', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Історія порожня'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search_field')), 'flutter');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('history_flutter')), findsOneWidget);
    expect(find.text('Історія порожня'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(SearchHistoryService.storageKey), ['flutter']);
  });
}
