import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/member.dart';

void main() {
  testWidgets(
    'Nickname alone survives a failed save and re-opening the editor',
    (tester) async {
      final row = <String, dynamic>{
        'id': 'test',
        'place': 501,
        'seconds': 0,
        'days': 1,
        'theme': 0,
      };
      addTearDown(() {
        member.value = {};
      });
      int calls = 0;
      Future<Member> persist(String id, Member fields) async {
        if (++calls == 1) throw Exception('offline');
        return {...row, ...fields};
      }

      await tester.pumpWidget(
        MaterialApp(home: Editor(row, first: true, persist: persist)),
      );
      final save = find.widgetWithText(TextButton, 'Сохранить');
      await tester.tap(save);
      await tester.pump();
      expect(calls, 0);
      await tester.enterText(find.byType(TextField).first, '  Луна  ');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(member.value, isEmpty);
      expect(find.text('  Луна  '), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(member.value['nick'], 'Луна');
      expect(member.value['bio'], isNull);
      expect(member.value['avatar'], '25');
      expect(find.text('Профиль сохранён'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(home: Editor(member.value, persist: persist)),
      );
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        'Луна',
      );
    },
  );
}
