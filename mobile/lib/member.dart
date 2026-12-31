import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef Member = Map<String, dynamic>;
final member = ValueNotifier<Member>({});
SupabaseClient get db => Supabase.instance.client;
Future<void> visit([int watched = 0]) async {
  final id = db.auth.currentUser?.id;
  if (id == null) {
    member.value = {};
    return;
  }
  try {
    final r = await db.rpc('ani_visit', params: {'watched': watched}).single();
    if (db.auth.currentUser?.id == id && r['id'] == id) {
      final old = member.value;
      if (old['id'] == id && old['seconds'] > r['seconds']) return;
      member.value = r;
    }
  } catch (_) {
    if (db.auth.currentUser?.id == id && member.value['id'] != id)
      member.value = {'error': true};
  }
}

void listenAccount() {
  db.auth.onAuthStateChange.listen((event) {
    if (event.session?.user.id != member.value['id']) member.value = {};
    visit();
  }, onError: (_) {});
  visit();
}

const portraits = {
  25: 'Пикачу',
  133: 'Иви',
  94: 'Генгар',
  151: 'Мью',
  143: 'Снорлакс',
  6: 'Чаризард',
};
const tones = [
  0xff6832bd,
  0xffaa336c,
  0xff056965,
  0xff2355ab,
  0xffa7401a,
  0xff373849,
];
int points(Member m) =>
    (m['seconds'] as int) ~/ 60 * 5 + (m['days'] as int) * 10;
bool founder(Member m) =>
    m['place'] != null && m['place'] >= 1 && m['place'] <= 500;
Widget face(String? key, [double size = 54]) {
  final id = int.tryParse(key ?? '');
  final fallback = Icon(Icons.person, size: size * .6);
  return CircleAvatar(
    radius: size / 2,
    backgroundColor: Colors.white12,
    child: ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: key == null
            ? fallback
            : id != null
            ? Image.network(
                'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/$id.png',
                errorBuilder: (_, e, t) => fallback,
              )
            : Image.memory(
                base64Decode(key),
                fit: BoxFit.cover,
                errorBuilder: (_, e, t) => fallback,
              ),
      ),
    ),
  );
}

Widget banner(Member m, {VoidCallback? tap}) {
  final xp = points(m);
  return Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(tones[m['theme']]), const Color(0xff11101c)],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          onTap: tap,
          contentPadding: EdgeInsets.zero,
          leading: face(m['avatar']),
          title: Text(
            m['nick'] ?? 'Ваш профиль',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
          ),
          trailing: tap == null ? null : const Icon(Icons.edit_outlined),
          subtitle: founder(m)
              ? Text(
                  '✦  Олд  ·  №${m["place"]}',
                  style: const TextStyle(
                    color: Color(0xffffe797),
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(color: Colors.orange, blurRadius: 9),
                      Shadow(color: Colors.pinkAccent, blurRadius: 18),
                    ],
                  ),
                )
              : null,
        ),
        if (m['bio'] != null)
          Text(m['bio'], maxLines: 4, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 14),
        Text('Уровень ${xp ~/ 100 + 1}    ·    ${xp % 100} / 100 XP'),
        const SizedBox(height: 7),
        LinearProgressIndicator(
          value: xp % 100 / 100,
          color: const Color(0xffcfbaff),
        ),
      ],
    ),
  );
}

class Editor extends StatefulWidget {
  final Member data;
  final bool first;
  const Editor(this.data, {this.first = false, super.key});
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  late final nick = TextEditingController(text: widget.data['nick']),
      bio = TextEditingController(text: widget.data['bio']);
  late String? pic = widget.data['avatar'];
  late int tone = widget.data['theme'];
  String error = '';
  bool busy = false;
  @override
  void dispose() {
    nick.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> gallery() async {
    try {
      final f = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 320,
        maxHeight: 320,
        requestFullMetadata: false,
      );
      if (f == null) return;
      final codec = await ui.instantiateImageCodec(await f.readAsBytes());
      final img = (await codec.getNextFrame()).image;
      codec.dispose();
      final record = ui.PictureRecorder();
      final canvas = Canvas(record);
      canvas.drawImageRect(
        img,
        Alignment.center.inscribe(
          Size.square(
            (img.width < img.height ? img.width : img.height).toDouble(),
          ),
          Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        ),
        const Rect.fromLTWH(0, 0, 144, 144),
        Paint()..filterQuality = FilterQuality.high,
      );
      final picture = record.endRecording();
      final cropped = await picture.toImage(144, 144);
      img.dispose();
      picture.dispose();
      final bytes = await cropped.toByteData(format: ui.ImageByteFormat.png);
      cropped.dispose();
      if (mounted)
        setState(() {
          pic = base64Encode(bytes!.buffer.asUint8List());
          error = '';
        });
    } catch (_) {
      if (mounted)
        setState(() => error = 'Не удалось открыть фото. Выберите другое.');
    }
  }

  Member get draft => {
    'nick': nick.text.trim(),
    'bio': bio.text.trim(),
    'avatar': pic,
    'theme': tone,
  };
  Future<void> save() async {
    if (nick.text.trim().length < 2 || bio.text.trim().isEmpty || pic == null) {
      setState(
        () =>
            error = 'Введите ник от двух символов, описание и выберите аватар.',
      );
      return;
    }
    setState(() => busy = true);
    try {
      final updated = await db
          .from('ani_members')
          .update(draft)
          .eq('id', widget.data['id'])
          .select()
          .single();
      if (db.auth.currentUser?.id == updated['id']) member.value = updated;
      if (mounted && !widget.first) Navigator.pop(context);
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          error = 'Не удалось сохранить профиль. Проверьте сеть и поля.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.first ? 'Завершите регистрацию' : 'Оформление'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        banner({
          ...widget.data,
          ...draft,
          if (nick.text.trim().isEmpty) 'nick': 'Ваш ник',
        }),
        TextField(
          controller: nick,
          maxLength: 24,
          decoration: const InputDecoration(labelText: 'Ник'),
          onChanged: (_) => setState(() {}),
        ),
        TextField(
          controller: bio,
          maxLength: 180,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'О себе'),
          onChanged: (_) => setState(() {}),
        ),
        const Text('Аватар  ·  Pokémon / PokeAPI'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final p in portraits.entries)
              Tooltip(
                message: p.value,
                child: InkWell(
                  onTap: () => setState(() => pic = p.key.toString()),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: pic == p.key.toString()
                        ? Colors.deepPurpleAccent
                        : Colors.transparent,
                    child: face(p.key.toString()),
                  ),
                ),
              ),
          ],
        ),
        TextButton.icon(
          onPressed: gallery,
          icon: const Icon(Icons.photo_outlined),
          label: const Text('Выбрать из галереи'),
        ),
        const Text('Фон профиля'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 9,
          runSpacing: 8,
          children: [
            for (int i = 0; i < tones.length; i++)
              InkWell(
                onTap: () => setState(() => tone = i),
                child: CircleAvatar(
                  backgroundColor: Color(tones[i]),
                  child: tone == i
                      ? const Icon(Icons.check, color: Colors.white)
                      : null,
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (error.isNotEmpty) Text(error),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Сохранить'),
        ),
        if (widget.first)
          TextButton(
            onPressed: () => db.auth.signOut(scope: SignOutScope.local),
            child: const Text('Выйти'),
          ),
      ],
    ),
  );
}

List<(String, int, int, String)> milestones(Member m) {
  final days = m['days'] as int, minutes = (m['seconds'] as int) ~/ 60;
  return [
    ('Свой стиль', m['nick'] == null ? 0 : 1, 1, 'профиль'),
    for (final n in [1, 3, 7, 14, 30, 60, 100, 180, 365])
      (
        switch (n) {
          1 => 'Первый вход',
          7 => 'Семь встреч',
          30 => 'Постоянный зритель',
          365 => 'Год вместе',
          _ => 'В клубе · $n',
        },
        days,
        n,
        'дн.',
      ),
    for (final n in [
      1,
      10,
      24,
      60,
      120,
      300,
      600,
      1200,
      3000,
      6000,
      12000,
      30000,
    ])
      (
        switch (n) {
          1 => 'Первый кадр',
          24 => 'Длина серии',
          60 => 'Час аниме',
          600 => 'Знаток жанра',
          6000 => 'Легенда экрана',
          _ => 'Киномарафон · $n',
        },
        minutes,
        n,
        'мин.',
      ),
    for (final n in [2, 5, 10, 25, 50, 100, 250, 500])
      ('Высота $n', points(m) ~/ 100 + 1, n, 'ур.'),
  ];
}

class Awards extends StatelessWidget {
  const Awards({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Достижения')),
    body: ValueListenableBuilder(
      valueListenable: member,
      builder: (context, m, _) {
        if (m['id'] == null)
          return const Center(
            child: Text('Войдите в профиль для учёта прогресса'),
          );
        final goals = milestones(m);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            banner(m),
            const SizedBox(height: 16),
            const Text(
              '+5 XP за минуту просмотра · +10 XP за день входа (UTC)\n100 XP за уровень',
            ),
            const SizedBox(height: 16),
            Text(
              'Открыто ${goals.where((g) => g.$2 >= g.$3).length} из ${goals.length}',
            ),
            for (final g in goals)
              ListTile(
                leading: Icon(
                  g.$2 >= g.$3 ? Icons.emoji_events : Icons.lock_outline,
                  color: g.$2 >= g.$3 ? Colors.amber : Colors.white38,
                ),
                title: Text(g.$1),
                subtitle: LinearProgressIndicator(
                  value: (g.$2 / g.$3).clamp(0.0, 1.0),
                ),
                trailing: Text('${g.$2.clamp(0, g.$3)} / ${g.$3} ${g.$4}'),
              ),
          ],
        );
      },
    ),
  );
}

class WatchMeter {
  final clock = Stopwatch()..start();
  int? position, time;
  int pending = 0;
  void sample(int ms, bool playing, double speed) {
    final now = clock.elapsedMilliseconds;
    if (playing && time != null) {
      final delta = ms - position!, elapsed = now - time!;
      if (delta > 0 &&
          elapsed > 0 &&
          elapsed < 3000 &&
          delta <= elapsed * speed + 350) {
        pending += (delta / speed).round().clamp(0, elapsed);
      }
    }
    position = ms;
    time = playing ? now : null;
    if (pending >= 15000) flush(continuing: true);
  }

  void flush({bool continuing = false}) {
    final n = pending ~/ 1000;
    pending %= 1000;
    if (n > 0 && db.auth.currentUser != null) visit(n);
    if (!continuing) time = null;
  }
}
