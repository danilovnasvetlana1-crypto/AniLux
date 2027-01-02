import 'package:anilux/main.dart' show BannerPhysics;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:anilux/catalog.dart';
import 'package:anilux/design.dart';
import 'package:anilux/winter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Season metadata follows upstream fields', () {
    final v = normalize(Source.vost, {'id': 5, 'title': 'Сериал [1-6 из 12]'});
    expect(v['episodeCount'], 12);
    expect(v['statusLabel'], 'Онгоинг');
    final a = normalize(Source.shiki, {
      'id': 4,
      'name': 'Анонс',
      'status': 'anons',
      'episodes': 0,
    });
    expect(a['statusLabel'], 'Не вышел');
    expect(a['episodeCount'], isNull);
  });
  for (final light in [false, true]) {
    testWidgets('Swipe and indicator at 320 dp (light=$light)', (t) async {
      snowDay.value = light;
      addTearDown(() => snowDay.value = false);
      await t.binding.setSurfaceSize(const Size(320, 570));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final c = PageController(viewportFraction: .94);
      final item = normalize(Source.libria, {
        'id': 1,
        'name': {'main': 'Хантер х Хантер'},
        'year': 2011,
        'episodes_total': 148,
        'is_ongoing': false,
        'genres': ['Сёнен', 'Фэнтези'],
        'type': {'value': 'TV'},
      });
      await t.pumpWidget(
        MaterialApp(
          theme: light ? dayTheme : theme,
          home: Scaffold(
            body: WinterSky(
              Column(
                children: [
                  SizedBox(
                    height: 406,
                    child: PageView.builder(
                      controller: c,
                      dragStartBehavior: DragStartBehavior.down,
                      physics: const BannerPhysics(),
                      itemCount: 3,
                      itemBuilder: (_, i) => AuroraSlide(
                        c,
                        i,
                        Feature(
                          item,
                          open: () {},
                          save: () {},
                          saved: false,
                          onFavorite: () {},
                        ),
                      ),
                    ),
                  ),
                  LuxOrbit(c, 3),
                ],
              ),
            ),
            bottomNavigationBar: LuxBar(0, (_) {}),
          ),
        ),
      );
      await t.pump();
      expect(
        t.widget<Text>(find.text('Хантер х Хантер').first).style?.color,
        light ? dayInk : Colors.white,
      );
      expect(find.text('148 сер.'), findsWidgets);
      expect(find.textContaining('2011'), findsWidgets);
      expect(find.textContaining('AniLibria'), findsNothing);
      expect(find.textContaining('РЕКОМЕНДУЕМ'), findsNothing);
      await t.drag(find.byType(PageView), const Offset(-215, 0));
      await t.pump();
      await t.pump(const Duration(milliseconds: 850));
      expect(c.page, closeTo(1, .01));
      await t.fling(find.byType(PageView), const Offset(-55, 0), 800);
      await t.pump();
      await t.pump(const Duration(milliseconds: 850));
      expect(c.page, closeTo(2, .01));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      c.dispose();
    });
  }
}
