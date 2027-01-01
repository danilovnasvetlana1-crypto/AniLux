// Test entry point only for the CI x64 emulator. ARM64 always uses lib/main.dart.
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anilux/main.dart' as app;
import 'package:anilux/catalog.dart';
import 'package:anilux/mascot.dart';
import 'package:anilux/showcase.dart';
import 'package:anilux/ice_ui.dart';
import 'package:anilux/snow_draw.dart';
import 'package:anilux/winter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Small public metadata snapshot for testing warm starts without a video service.
  final cached = [
    for (final row in <Json>[
      {
        "id": 4085,
        "title": "Герб демонов / Demons Crest [1-10 из 12+]",
        "year": "2026",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-11/1794045160_1.png",
      },
      {
        "id": 4133,
        "title":
            "Эльф-реинкарнатор, достигший вершин магии, стал живой легендой благодаря своей долгой жизни / Majutsu wo Kiwamete Tabi ni Deta Tensei Elf, Moteamashita Jumyou de Ikeru Densetsu to Naru [1 из 12+] [2 серия - 6 января]",
        "year": "2027",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-12/1798185261_1.png",
      },
      {
        "id": 4002,
        "title":
            "Детектив уже мёртв (второй сезон) / Tantei wa Mou, Shindeiru. Season 2 [1-13 из 13]",
        "year": "2026",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-09/1789626468_1.jpg",
      },
      {
        "id": 3988,
        "title":
            "Вечная воля (четвёртый сезон) / Yi Nian Yong Heng: Wanjie Ji [1-26 из 46]",
        "year": "2026",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-07/1784967615_screenshot_7.png",
      },
      {
        "id": 4153,
        "title":
            "Расколотая битвой синева небес: Битва двух императоров / Doupo Cangqiong Movie: Shuang Di Zhi Zhan [1 из 1]",
        "year": "2026",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-12/1798557527_1.png",
      },
      {
        "id": 4087,
        "title": "Пылающий огонь / Huowang [1-6 из 12+]",
        "year": "2026",
        "urlImagePreview":
            "https://static.openni.ru/uploads/posts/2026-12/1797083255_1.png",
      },
    ])
      normalize(Source.vost, row),
  ];
  // Isolated playback state. Never contact a video host or record a real play.
  SharedPreferences.setMockInitialValues({
    'cache35.vost': jsonEncode(cached),
    'cache35.catalog39': jsonEncode(
      parseDiscovery({
        'popular': <Json>[
          {
            "id": "25777",
            "name": "Shingeki no Kyojin Season 2",
            "russian": "Атака титанов 2",
            "kind": "tv",
            "status": "released",
            "rating": "r",
            "episodes": 12,
            "airedOn": {"year": 2017, "month": 4, "day": 1},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/25777/284bf6fdc32c1240d1501f0ae849b7fc.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/25777/main-9bcad9468871d1a814aa79be475ecc8b.webp",
            },
          },
          {
            "id": "18397",
            "name": "Shingeki no Kyojin OVA",
            "russian": "Атака титанов OVA",
            "kind": "ova",
            "status": "released",
            "rating": "r",
            "episodes": 3,
            "airedOn": {"year": 2013, "month": 12, "day": 9},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/18397/08ab985fcbe5e023e58d85412eb7d9e6.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/18397/main-66d9f0951268260352b0f2ef7a22b552.webp",
            },
          },
          {
            "id": "25781",
            "name": "Shingeki no Kyojin: Kuinaki Sentaku",
            "russian": "Атака титанов: Выбор без сожалений",
            "kind": "ova",
            "status": "released",
            "rating": "r",
            "episodes": 2,
            "airedOn": {"year": 2014, "month": 12, "day": 9},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/25781/649324642e35b46236a89a85e1f092d9.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/25781/main-1703086ff72a59fae00eb85107817f72.webp",
            },
          },
          {
            "id": "31374",
            "name": "Shingeki! Kyojin Chuugakkou",
            "russian": "Атака! Титаны средней школы",
            "kind": "tv",
            "status": "released",
            "rating": "pg_13",
            "episodes": 12,
            "airedOn": {"year": 2015, "month": 10, "day": 4},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/31374/32558f9fbcc218f31929c21ae31d8c86.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/31374/main-920b265e23257c32711453be12ef3b62.webp",
            },
          },
          {
            "id": "36106",
            "name": "Shingeki no Kyojin: Lost Girls",
            "russian": "Атака титанов: Потерянные девушки",
            "kind": "ova",
            "status": "released",
            "rating": "r",
            "episodes": 3,
            "airedOn": {"year": 2017, "month": 12, "day": 8},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/36106/5a99a48d7c41949e9ef1a3e186c12358.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/36106/main-2e96a94a596ea44893930e0f070295ae.webp",
            },
          },
          {
            "id": "19285",
            "name": "Shingeki no Kyojin: Ano Hi Kara",
            "russian": "Атака титанов: Рекап",
            "kind": "tv_special",
            "status": "released",
            "rating": "r",
            "episodes": 1,
            "airedOn": {"year": 2013, "month": 7, "day": 7},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/19285/92fdcba30a2682b4e05861c5605686bc.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/19285/main-db03fba5c804c3d37ed533b676596169.webp",
            },
          },
          {
            "id": "23775",
            "name": "Shingeki no Kyojin Movie 1: Guren no Yumiya",
            "russian": "Атака титанов: Багровые луки и стрелы",
            "kind": "movie",
            "status": "released",
            "rating": "r",
            "episodes": 1,
            "airedOn": {"year": 2014, "month": 11, "day": 22},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/23775/dbbb62bf4d468ad47c1ec915cdb92f96.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/23775/main-5d4d3afb25fb9f8b29352dcf88b16a38.webp",
            },
          },
          {
            "id": "23777",
            "name": "Shingeki no Kyojin Movie 2: Jiyuu no Tsubasa",
            "russian": "Атака титанов: Крылья свободы",
            "kind": "movie",
            "status": "released",
            "rating": "r",
            "episodes": 1,
            "airedOn": {"year": 2015, "month": 6, "day": 27},
            "poster": {
              "originalUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/23777/34f98984a5fbd4a2544431cc19f2b328.jpeg",
              "mainUrl":
                  "https://img.shikiimg.com/uploads/poster/animes/23777/main-96578aa70de2a5bbeea9e56aea92c56b.webp",
            },
          },
        ],
      }).first,
    ),
    'history': <String>[jsonEncode(cached.first)],
    'last:vost:4085': 2,
    'count:vost:4085': 10,
    'duration:vost:4085': 1440,
    'pos:vost:4085': 612,
  });
  await app.main();
  // CI uses software rendering. Exercise motion after the adaptive fallback
  // has been verified separately on the same emulator. Never override OS settings.
  reducedEffects.addListener(() {
    if (reducedEffects.value) {
      debugPrint("ICE_CHECK adaptive fallback");
      scheduleMicrotask(() => reducedEffects.value = false);
    }
  });
  final seen = <String>{};
  void report(String event) {
    if (seen.add(event)) debugPrint('ICE_CHECK $event');
  }

  void inspect(Element e) {
    final w = e.widget;
    if (w is WinterSky) {
      report(
        "system motion ${!MediaQuery.disableAnimationsOf(e)} adaptive limit ${reducedEffects.value}",
      );
    }
    if (w is Hero) report("poster ${w.tag}");
    if (w is IceLoading) report('loading');
    if (w is IcePress) report('glass');
    if (w is SnowShelf) report('shelf');
    if (w is SnowDraw) report('draw');
    if (w is CatalogCover) report(w.dense ? 'dense' : 'large');
    if (w is PageView && w.key == const PageStorageKey('recommendations')) {
      final PageController? c = w.controller;
      if (c != null &&
          c.positions.length == 1 &&
          c.position.hasContentDimensions)
        report('banner page ${c.page?.round()}');
    }
    if (w is LinearProgressIndicator && w.value == 612 / 1440)
      report('resume progress');
    if (w is Text && w.data?.contains('Серия 3') == true) report('episode');
    if (w is CustomPaint) {
      final p = w.painter;
      if (p is SkyPainter && p.clock.value > 0) report('snowfall');
      if (p is SnowPainter) report('burst');
      if (p is PetPainter && p.alternate)
        report(p.phase.value >= .5 ? 'pet run' : 'pet scratch');
    }
    e.visitChildren(inspect);
  }

  Timer.periodic(const Duration(milliseconds: 240), (timer) {
    if (timer.tick > 620) {
      timer.cancel();
      return;
    }
    WidgetsBinding.instance.rootElement?.visitChildren(inspect);
  });
}
