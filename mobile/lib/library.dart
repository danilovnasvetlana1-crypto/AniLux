import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'member.dart';
import 'catalog.dart';

String scope(String? id, String k) => id == null ? k : 'library.$id.$k';

class Library {
  final SharedPreferences p;
  final String? id;
  Library(this.p, this.id);
  String key(String k) => scope(id, k);
  final status = ValueNotifier('На устройстве');
  final changes = ValueNotifier(0);
  int revision = 0;
  bool running = false, again = false;
  List<Json> rows(String k) => (p.getStringList(key(k)) ?? [])
      .map((s) => jsonDecode(s) as Json)
      .toList();
  void list(String k, List<Json> data) {
    final value = data.map(jsonEncode).toList();
    p.setStringList(key(k), value);
    dirty(k);
  }

  void number(String k, int n, {bool send = true}) {
    p.setInt(key(k), n);
    dirty(k, send);
  }

  void dirty(String k, [bool send = true]) {
    revision++;
    if (id == null) return;
    p.setBool(key('dirty.$k'), true);
    if (send) sync();
  }

  Future<void> sync({bool pull = false}) async {
    if (id == null || db.auth.currentUser?.id != id) return;
    if (running) {
      again = true;
      return;
    }
    running = true;
    status.value = 'Синхронизация…';
    try {
      final prefix = key('dirty.');
      final local = {
        for (final k in p.getKeys().where((s) => s.startsWith(prefix)))
          k.substring(prefix.length):
              p.get(key(k.substring(prefix.length))) ??
              (k.startsWith('${prefix}score') ? 0 : null),
      };
      if (local.isNotEmpty) {
        await db
            .from('ani_sync')
            .upsert([
              for (final e in local.entries)
                {'owner': id, 'k': e.key, 'v': e.value},
            ])
            .timeout(const Duration(seconds: 15));
        for (final e in local.entries) {
          if (jsonEncode(
                p.get(key(e.key)) ?? (e.key.startsWith('score') ? 0 : null),
              ) ==
              jsonEncode(e.value))
            await p.remove(key('dirty.${e.key}'));
        }
      }
      if (pull) {
        final snapshot = revision;
        for (int offset = 0; ; offset += 500) {
          final data = await db
              .from('ani_sync')
              .select('k,v')
              .eq('owner', id!)
              .order('k')
              .range(offset, offset + 499)
              .timeout(const Duration(seconds: 15));
          if (revision != snapshot) break;
          for (final row in data) {
            final String k = row['k'];
            if (p.containsKey(key('dirty.$k'))) continue;
            if ([
                  'saved',
                  'history',
                  'favorites',

                  'shelves',
                  'reminders',
                  'seeds',
                  'hearts',
                  'rated',
                  'characters',
                  'ignored',
                  'genres',
                  'searches',
                ].contains(k) &&
                row['v'] is List) {
              final values = List<String>.from(row['v']);
              for (final s in values) {
                if (jsonDecode(s) is! Json) throw const FormatException();
              }
              await p.setStringList(key(k), values);
            } else if (k.startsWith('score') && row['v'] == 0) {
              await p.remove(key(k));
            } else if (row['v'] is int) {
              await p.setInt(key(k), row['v']);
            }
          }
          if (data.length < 500) break;
        }
        changes.value++;
      }
      status.value = 'Сохранено в облаке';
    } catch (_) {
      status.value = 'Нет синхронизации · повторить';
    } finally {
      running = false;
      if (again) {
        again = false;
        sync(pull: true);
      }
    }
  }

  void importGuest() {
    for (final k in ['saved', 'history', 'favorites']) {
      final items = rows(k);
      for (final item in Library(p, null).rows(k)) {
        if (!items.any((r) => r['key'] == item['key'])) items.add(item);
      }
      list(k, items);
    }
    for (final k in p.getKeys().where(
      (s) =>
          RegExp(r'^(?:last:|score)?(?:vost|libria|shiki|list):').hasMatch(s),
    )) {
      if (!p.containsKey(key(k)) && p.get(k) is int)
        number(k, p.getInt(k)!, send: false);
    }
    changes.value++;
    sync();
  }
}

List<Json> recommend(List<Json> source, List<Json> liked) {
  final genres = liked.expand((v) => (v['genres'] as List?) ?? []).toSet();
  int rank(Json v) =>
      ((v['genres'] as List?) ?? []).where(genres.contains).length;
  final result = source
      .where((r) => rank(r) > 0 && !liked.any((x) => x['key'] == r['key']))
      .toList();
  result.sort((a, b) => rank(b).compareTo(rank(a)));
  return result.take(12).toList();
}

const project = 'danilovnasvetlana1-crypto/AniLux';
Future<int> latestBuild() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final req = await client.getUrl(
      Uri.parse(
        'https://raw.githubusercontent.com/$project/flutter-build/mobile/pubspec.yaml',
      ),
    );
    final res = await req.close().timeout(const Duration(seconds: 10));
    final text = await utf8.decoder.bind(res).join();
    return int.parse(RegExp(r'version: .*\+(\d+)').firstMatch(text)!.group(1)!);
  } finally {
    client.close(force: true);
  }
}

Future<void> openUpdates() => launchUrl(
  Uri.parse('https://github.com/$project/actions/workflows/android.yml'),
  mode: LaunchMode.externalApplication,
);
final libraries = <String?, Library>{};
Library libraryFor(SharedPreferences p, String? id) =>
    libraries.putIfAbsent(id, () => Library(p, id));
