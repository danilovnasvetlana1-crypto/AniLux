import 'package:anilux/bubble.dart';
import 'package:anilux/design.dart';
import 'package:anilux/member.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('public handle is normalized and system aliases cannot be claimed', () {
    expect(cleanHandle(' @Mika_2 '), 'mika_2');
    for (final invalid in [
      'a',
      'ab',
      'a@b',
      '1abc',
      'эй',
      'a b',
      'lux_9',
      'a' * 25,
    ]) {
      expect(validHandle(invalid, 7), false);
    }
    expect(validHandle('lux_7', 7), true);
    expect(validHandle('fox', 7), true);
  });
  testWidgets('Reply adds an @mention without deleting the draft', (
    tester,
  ) async {
    final draft = TextEditingController(text: 'Привет');
    addTearDown(draft.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Bubble(
            {
              'place': 12,
              'handle': 'moon',
              'nick': 'Луна',
              'body': 'Есть новости?',
              'mine': false,
            },
            draft,
            () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.reply_rounded));
    await tester.tap(find.byIcon(Icons.reply_rounded));
    expect(draft.text, '@moon Привет');
  });
  testWidgets('Compact navigation switches to profile', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    int tab = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(bottomNavigationBar: LuxBar(tab, (i) => tab = i)),
      ),
    );
    await tester.tap(find.text('Профиль'));
    expect(tab, 4);
  });
}
