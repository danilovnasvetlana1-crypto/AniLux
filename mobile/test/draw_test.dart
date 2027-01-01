import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/snow_draw.dart';

void main() {
  test('Ongoing counts distinguish published episodes and announced total', () {
    final r = normalize(Source.vost, {'id': 4, 'title': 'Сериал [1-6 из ?]'});
    expect(episodeLabel(r), 'Вышло 6 сер.');
    expect(episodeLabel({...r, 'episodeCount': 12}), 'Вышло 6 из 12');
    expect(episodeLabel({}), isNull);
    expect(episodeLabel({'episodeCount': 13}), '13 сер.');
  });
  final first = <String, dynamic>{
    'key': 'vost:1',
    'title': 'Путь',
    'year': '2020',
    'score': 8.5,
    'episodeCount': 12,
    'sid': '10',
  };
  final next = <String, dynamic>{
    'key': 'vost:2',
    'title': 'Море',
    'year': '2021',
  };
  test('Different providers of the same title cannot repeat', () {
    expect(
      drawNext(
        [
          first,
          {...first, 'key': 'libria:3'},
        ],
        identityOf(first),
        Random(1),
      ),
      isNull,
    );
  });
  testWidgets('Draw, repeat and open on narrow phone', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 540));
    addTearDown(() => t.binding.setSurfaceSize(null));
    Json? selected;
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () async {
                selected = await showGeneralDialog<Json>(
                  context: c,
                  transitionDuration: Duration.zero,
                  pageBuilder: (_, a, b) =>
                      SnowDraw([first, next], first, (_) {}),
                );
              },
              child: const Text('Выбрать'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Выбрать'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1700));
    expect(find.text('Путь'), findsOneWidget);
    await t.ensureVisible(find.text('Ещё раз'));
    await t.tap(find.text('Ещё раз'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1700));
    expect(find.text('Море'), findsOneWidget);
    await t.ensureVisible(find.text('Смотреть'));
    await t.tap(find.text('Смотреть'));
    await t.pump();
    await t.pump();
    expect(selected, next);
  });
}
