import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/reel.dart';
import 'package:anilux/work.dart';
import 'package:anilux/title_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ep = playlist([
    {'name': '12 серия', 'hd': 'https://example.org/video'},
  ], true).single;
  test('Filters distinguish episode 2 from 12 and use watched flag', () {
    expect(episodeMatches(ep, 0, false, '2'), false);
    expect(episodeMatches(ep, 1, false, '12'), true);
    expect(episodeMatches(ep, 2, false, ''), false);
    expect(episodeMatches(ep, 2, true, 'СЕРИЯ'), true);
  });
  test('Unequal playlists match only unambiguous episode numbers', () {
    Release voice(List<String> names) => (
      item: <String, dynamic>{},
      parts: playlist([
        for (final n in names)
          {'name': 'Серия $n', 'hd': 'https://example.org/$n',
           'preview': 'https://example.org/$n.jpg'},
      ], true),
    );
    final base = (item: <String, dynamic>{}, parts: [ep]);
    final alt = voice(['1', '12.5', '12']);
    expect(frameFor([base, alt], 0, 0), 'https://example.org/12.jpg');
    expect(frameFor([base, voice(['12', '12'])], 0, 0), isNull);
    expect(episodeMatches(alt.parts[1], 0, false, '12'), isFalse);
    expect(episodeMatches(alt.parts[1], 0, false, '12.5'), isTrue);
  });
  testWidgets('Compact external audience and episode preview', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Audience(
                {'on_hold': 12, 'completed': 35000, 'dropped': 6},
                [
                  {'score': 10, 'count': 12},
                ],
              ),
              EpisodePreview(
                {'key': 'vost:154'},
                ep,
                null,
                null,
                () {},
                minutes: 24,
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Отложено'), findsOneWidget);
    expect(find.text('Брошено'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('12 серия'), findsOneWidget);
    expect(find.textContaining('24 мин'), findsOneWidget);
  });
}
