import 'dart:async';
import 'package:flutter/material.dart';
import 'catalog.dart';
import 'design.dart';
import 'library.dart';
import 'mascot.dart';
import 'shelves.dart';

DateTime day(DateTime d, [int delta = 0]) =>
    DateTime(d.year, d.month, d.day + delta);
DateTime air(Json r) => DateTime.fromMillisecondsSinceEpoch(r['at']);
String two(int v) => v.toString().padLeft(2, '0');
String stamp(DateTime d) =>
    '${two(d.day)}.${two(d.month)} в ${two(d.hour)}:${two(d.minute)}';
List<Json> parseCalendar(List raw) {
  final rows = <Json>[];
  for (final v in raw) {
    final d = DateTime.tryParse(v['next_episode_at'] ?? '');
    final a = v['anime'];
    if (d == null || a is! Json || ['rx', 'r_plus'].contains(a['rating']))
      continue;
    rows.add({
      ...normalize(Source.shiki, a),
      'at': d.millisecondsSinceEpoch,
      'next': v['next_episode'],
    });
  }
  return rows..sort((a, b) => air(a).compareTo(air(b)));
}

Future<List<Json>> calendar() async =>
    parseCalendar(await getPublic(Uri.parse('$shiki/api/calendar')));
const filters = [
  'Все аниме',
  'Мой список',
  'Уже вышли',
  'Ожидаются',
  'С уведомлениями',
];
const months = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];

class Schedule extends StatefulWidget {
  final Future<List<Json>> data;
  final ValueChanged<Json> open;
  final Library lib;
  final VoidCallback expand;
  final ValueChanged<Json>? play;
  final bool compact;
  const Schedule(
    this.data,
    this.open,
    this.lib,
    this.expand, {
    this.play,
    this.compact = true,
    super.key,
  });
  @override
  State<Schedule> createState() => _Schedule();
}

class _Schedule extends State<Schedule> {
  late Future<List<Json>> data = widget.data;
  DateTime now = DateTime.now();
  late DateTime selected = day(now);
  int filter = 0;
  late final timer = Timer.periodic(const Duration(minutes: 1), (_) => tick());
  late final life = AppLifecycleListener(onResume: tick);
  @override
  void initState() {
    super.initState();
    timer;
    life;
  }

  @override
  void didUpdateWidget(Schedule old) {
    super.didUpdateWidget(old);
    if (old.data != widget.data) data = widget.data;
  }

  void tick() {
    if (!mounted ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed)
      return;
    final next = DateTime.now();
    setState(() {
      if (day(next) != day(now)) {
        if (selected == day(now)) selected = day(next);
        data = calendar();
      }
      now = next;
    });
  }

  @override
  void dispose() {
    timer.cancel();
    life.dispose();
    super.dispose();
  }

  void move(int d) => setState(() => selected = day(selected, d));
  Widget controls() {
    final monday = day(selected, 1 - selected.weekday);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: SparkTitle('Расписание')),
            TextButton(
              onPressed: () => setState(() => selected = day(now)),
              child: const Text('Сегодня'),
            ),
            IconButton(
              tooltip: 'Дата',
              icon: const Icon(Icons.calendar_month),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: selected,
                  firstDate: DateTime(1990),
                  lastDate: DateTime(2100),
                );
                if (mounted && d != null) setState(() => selected = d);
              },
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => move(-7),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${months[selected.month - 1]} ${selected.year}'),
            IconButton(
              onPressed: () => move(7),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => selected = day(monday, i)),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      gradient: day(monday, i) == selected ? wash : null,
                      borderRadius: BorderRadius.circular(14),
                      border: day(monday, i) == day(now)
                          ? Border.all(color: ice)
                          : null,
                    ),
                    child: Text(
                      '${const ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"][i]}\n${day(monday, i).day}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (i, label) in filters.indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 6, top: 8, bottom: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: i == filter,
                    onSelected: (_) => setState(() => filter = i),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Json>>(
    future: data,
    builder: (_, snap) {
      final l = widget.lib;
      final subs = l.rows('reminders').map((r) => r['key']).toSet();
      final saved = [
        ...l.rows('saved'),
        ...l.rows('shelves'),
        ...l.rows('favorites'),
      ];
      bool matches(Json r) => switch (filter) {
        1 => saved.any(
          (v) =>
              v['key'] == r['key'] ||
              v['sid'] == r['key'].toString().split(':').last ||
              v['title'] == r['title'],
        ),
        2 => !air(r).isAfter(now),
        3 => air(r).isAfter(now),
        4 => subs.contains(r['key']),
        _ => true,
      };
      final all = snap.data ?? <Json>[];
      var rows = all
          .where((r) => day(air(r)) == selected && matches(r))
          .toList();
      final fallback = widget.compact && rows.isEmpty;
      if (fallback)
        rows = all.where((r) => air(r).isAfter(now)).take(3).toList();
      if (widget.compact && !fallback)
        rows = [
          ...rows.where((r) => air(r).isAfter(now)),
          ...rows.where((r) => !air(r).isAfter(now)).toList().reversed,
        ].take(3).toList()..sort((a, b) => air(a).compareTo(air(b)));
      final widgets = <Widget>[
        if (widget.compact)
          InkWell(
            onTap: widget.expand,
            child: Row(
              children: [
                Expanded(
                  child: SparkTitle(
                    fallback ? 'Ближайшие серии' : 'Новые серии сегодня',
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          )
        else
          controls(),
        if (snap.hasError)
          TextButton.icon(
            onPressed: () => setState(() => data = calendar()),
            icon: const Icon(Icons.refresh),
            label: const Text('Загрузить расписание снова'),
          )
        else if (!snap.hasData)
          const LinearProgressIndicator()
        else if (rows.isEmpty) ...[
          if (!widget.compact) const LuxPet(size: 114),
          const Center(child: Text('Нет объявленных серий', style: caption)),
        ],
      ];
      String last = '';
      for (final r in rows) {
        final d = air(r), sub = subs.contains(r['key']);
        final group = const ['Ночью', 'Утром', 'Днём', 'Вечером'][d.hour ~/ 6];
        if (!widget.compact && last != group)
          widgets.add(Text(group, style: heading));
        last = group;
        final min = d.difference(now).inSeconds;
        final wait = (min / 60).ceil();
        widgets.add(
          Card(
            color: panel,
            margin: const EdgeInsets.symmetric(vertical: 6),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => widget.open(r),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(width: 62, height: 93, child: cover(r)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r['title'],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            [
                              if (seasonNumber(r) != null)
                                'Сезон ${seasonNumber(r)}',
                              if (r['next'] != null) 'Серия ${r["next"]}',
                              stamp(d),
                            ].join(' · '),
                            style: caption,
                          ),
                          Text(
                            min > 0
                                ? 'До эфира ${wait ~/ 60} ч ${wait % 60} мин'
                                : 'Время эфира прошло · перевод не подтверждён',
                            style: caption.copyWith(
                              color: min > 0 ? ice : muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (min <= 0 &&
                            widget.play != null &&
                            r['next'] != null)
                          IconButton(
                            tooltip: 'Найти и запустить серию',
                            onPressed: () => widget.play!(r),
                            icon: const Icon(Icons.manage_search, color: ice),
                          ),
                        IconButton(
                          tooltip: sub
                              ? 'Отключить напоминания'
                              : 'Напомнить в приложении',
                          onPressed: () => setState(
                            () => storeRow(l, 'reminders', r, remove: sub),
                          ),
                          icon: Icon(
                            sub
                                ? Icons.notifications_active
                                : Icons.notifications_none,
                            color: sub ? ice : muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      if (widget.compact)
        widgets.add(
          TextButton(
            onPressed: widget.expand,
            child: const Text('Всё расписание'),
          ),
        );
      if (widget.compact)
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: widgets),
        );
      return GestureDetector(
        onHorizontalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0).abs() > 150)
            move(d.primaryVelocity! < 0 ? 1 : -1);
        },
        child: ListView(
          key: const PageStorageKey('calendar'),
          padding: const EdgeInsets.all(12),
          children: widgets,
        ),
      );
    },
  );
}
