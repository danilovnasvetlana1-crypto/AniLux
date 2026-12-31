import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/discovery.dart';
import 'package:anilux/mascot.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Shikimori recommendations keep matching PVs and rank watching counts',
    () {
      Map<String, dynamic> row(int n) => {
        'id': '$n',
        'name': 'Name $n',
        'russian': 'Тайтл $n',
        'videos': [
          {'kind': 'op', 'url': 'https://youtu.be/12345678901'},
          {'kind': 'pv', 'url': 'https://youtu.be/abcdefghijk'},
        ],
        'statusesStats': [
          {'status': 'watching', 'count': n},
        ],
      };
      final groups = parseDiscovery({
        'popular': [row(2)],
        'watching': [row(1), row(4)],
      });
      expect(groups[0].single['pv'], isNull);
      expect(
        directPv('https://example.org/pv.mp4'),
        'https://example.org/pv.mp4',
      );
      expect(groups[1].first['key'], 'shiki:4');
      expect(directPv('https://example.org/watch?v=abcdefghijk'), isNull);
    },
  );
  testWidgets('Books and mascot fit a small phone', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    bool saved = false, opened = false;
    await t.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              BlueShelf(3, [
                for (int i = 0; i < 3; i++)
                  Poster(
                    {
                      'photo': 'https://example.com/$i',
                      'title': 'Тайтл',
                      'year': '2026',
                      'format': 'TV',
                      'score': 9.5,
                    },
                    false,
                    () => opened = true,
                    onSave: () => saved = true,
                    onShelf: true,
                  ),
              ]),
              const LuxPet(walking: true),
              const LuxPet(),
            ],
          ),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 210));
    await t.tap(find.byIcon(Icons.add_rounded).first);
    expect(saved, isTrue);
    expect(opened, isFalse);
    expect(t.takeException(), isNull);
  });
}
