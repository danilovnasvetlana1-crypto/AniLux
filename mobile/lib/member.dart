import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef Member = Map<String, dynamic>;
final member = ValueNotifier<Member>({});
SupabaseClient get db => Supabase.instance.client;
int profileRevision = 0;
Future<void> visit([int watched = 0]) async {
  final revision = profileRevision;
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
      if (old['id'] == id && revision != profileRevision) {
        member.value = {...old, 'days': r['days'], 'seconds': r['seconds']};
      } else {
        member.value = r;
      }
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
  if (key != null && int.tryParse(key) == null) {
    try {
      base64Decode(key);
    } catch (_) {
      key = null;
    }
  }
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

List<String> badges(Member m) => [
  'Зритель',
  if (founder(m)) 'Олд',
  if (points(m) >= 400) 'Сэнпай',
  if (points(m) >= 1500) 'Мастер',
  'Без титула',
];
String badge(Member m) => badges(m).contains(m['badge'])
    ? m['badge']
    : founder(m)
    ? 'Олд'
    : 'Зритель';
Widget banner(Member m, {VoidCallback? tap, ImageProvider? wall}) {
  final xp = points(m), title = badge(m);
  return Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      image: wall == null
          ? null
          : DecorationImage(image: wall, fit: BoxFit.cover),
      gradient: LinearGradient(
        colors: [Color(tones[m['theme']]), const Color(0xff100f18)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 28, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x11090910), Color(0xeb100e1d), Color(0xff100f19)],
        ),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: tap,
            borderRadius: BorderRadius.circular(60),
            child: Stack(
              children: [
                AvatarRing(m['frame'] ?? 0, face(m['avatar'], 96)),
                if (tap != null)
                  const Positioned(
                    right: 0,
                    bottom: 0,
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.deepPurpleAccent,
                      child: Icon(Icons.edit, size: 16, color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            m['nick'] ?? 'Ваш профиль',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontFamily: 'Dela', fontSize: 21),
          ),
          if (title != 'Без титула')
            Text(
              '✦  $title  ✦',
              style: TextStyle(
                color: title == 'Олд'
                    ? const Color(0xffffdc80)
                    : const Color(0xffc9b7ff),
                fontWeight: FontWeight.w900,
                fontSize: 17,
                shadows: [
                  Shadow(
                    color: title == 'Олд' ? Colors.orange : Colors.purpleAccent,
                    blurRadius: 14,
                  ),
                ],
              ),
            ),
          if (m['bio'] != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Text(
                m['bio'],
                textAlign: TextAlign.center,
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const Divider(color: Colors.white12),
          Text(
            'Уровень ${1 + xp ~/ 100}    ·    ${xp % 100} / 100 XP    ·    №${m["place"]}',
          ),
          const SizedBox(height: 9),
          LinearProgressIndicator(
            value: xp % 100 / 100,
            color: const Color(0xffb59aff),
            minHeight: 6,
            borderRadius: BorderRadius.circular(6),
          ),
          const SizedBox(height: 14),
          Text(
            '${m["seconds"] ~/ 3600} ч ${m["seconds"] ~/ 60 % 60} мин в аниме    •    Дней входа  ${m["days"]}',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    ),
  );
}

Future<Member> saveProfile(String id, Member fields) async {
  if (db.auth.currentUser?.id != id) throw StateError('session');
  final updated = await db
      .from('ani_members')
      .update(fields)
      .eq('id', id)
      .select()
      .single()
      .timeout(const Duration(seconds: 20));
  if (db.auth.currentUser?.id != id || updated['id'] != id)
    throw StateError('session');
  return updated;
}

class Editor extends StatefulWidget {
  final Member data;
  final bool first;
  final Future<Member> Function(String, Member) persist;
  const Editor(
    this.data, {
    this.first = false,
    this.persist = saveProfile,
    super.key,
  });
  @override
  State<Editor> createState() => _Editor();
}

class _Editor extends State<Editor> {
  late final nick = TextEditingController(text: widget.data['nick']),
      bio = TextEditingController(text: widget.data['bio']);
  late String? pic = widget.data['avatar'] ?? '25';
  late bool visible = widget.data['visible'] == true;
  late String chosen = badge(widget.data);
  late int frame = widget.data['frame'] ?? 0;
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
    'bio': bio.text.trim().isEmpty ? null : bio.text.trim(),
    'avatar': pic,
    'theme': tone,
    'frame': frame,
    'badge': chosen,
    'visible': visible,
  };
  Future<void> save() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    final fields = draft;
    final name = nick.text.trim();
    if (name.characters.length < 2 ||
        name.runes.length > 24 ||
        bio.text.trim().runes.length > 180) {
      setState(
        () => error = bio.text.trim().runes.length > 180
            ? 'Сократите описание до 180 символов'
            : 'Ник должен содержать от 2 до 24 символов',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final updated = await widget.persist(widget.data['id'], fields);
      if (!fields.entries.every((e) => updated[e.key] == e.value))
        throw StateError('fields');
      profileRevision++;
      member.value = updated;
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      if (!widget.first) Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Профиль сохранён')));
    } catch (e) {
      if (mounted)
        setState(() {
          busy = false;
          error = e is PostgrestException && e.code == '23505'
              ? 'Ник уже занят. Выберите другой.'
              : e is PostgrestException
              ? 'Не удалось сохранить профиль. Код ${e.code}. Повторите попытку.'
              : e is StateError
              ? 'Не удалось подтвердить сохранение. Откройте профиль заново.'
              : 'Проверьте подключение и нажмите «Сохранить» ещё раз.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.first ? 'Ваш профиль' : 'Оформление'),
      actions: [
        TextButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Сохраняю…' : 'Сохранить'),
        ),
      ],
    ),
    bottomNavigationBar: error.isEmpty
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                error,
                style: const TextStyle(color: Colors.orangeAccent),
              ),
            ),
          ),
    body: AbsorbPointer(
      absorbing: busy,
      child: ListView(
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
            decoration: const InputDecoration(
              labelText: 'Ник',
              hintText: 'От 2 до 24 символов',
            ),
            onChanged: (_) => setState(() {}),
          ),
          TextField(
            controller: bio,
            maxLength: 180,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'О себе (необязательно)',
            ),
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
          const SizedBox(height: 14),
          const Text('Рамка аватара'),
          Wrap(
            spacing: 8,
            children: [
              for (int i = 0; i < 4; i++)
                ChoiceChip(
                  label: Text(['Ирис', 'Сакура', 'Лёд', 'Солнце'][i]),
                  selected: frame == i,
                  onSelected: (_) => setState(() => frame = i),
                ),
            ],
          ),
          const Text('Титул'),
          Wrap(
            spacing: 6,
            children: [
              for (final b in badges(widget.data))
                ChoiceChip(
                  label: Text(b),
                  selected: b == chosen,
                  onSelected: (_) => setState(() => chosen = b),
                ),
            ],
          ),
          const Text('Сэнпай с уровня 5 · Мастер с уровня 16'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Показывать профиль зрителям'),
            subtitle: const Text(
              'Другие участники увидят фото, ник, описание, титул, номер и статистику и смогут поставить лайк.',
            ),
            value: visible,
            onChanged: (v) => setState(() => visible = v),
          ),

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

class AvatarRing extends StatefulWidget {
  final int frame;
  final Widget child;
  const AvatarRing(this.frame, this.child, {super.key});
  @override
  State<AvatarRing> createState() => _AvatarRing();
}

class _AvatarRing extends State<AvatarRing>
    with SingleTickerProviderStateMixin {
  late final spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    animate();
  }

  @override
  void didUpdateWidget(AvatarRing old) {
    super.didUpdateWidget(old);
    animate();
  }

  void animate() {
    if (widget.frame == 0 || MediaQuery.disableAnimationsOf(context)) {
      spin.stop();
    } else if (!spin.isAnimating) {
      spin.repeat();
    }
  }

  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = [
      Colors.deepPurpleAccent,
      Colors.pinkAccent,
      Colors.cyanAccent,
      Colors.amber,
    ][widget.frame];
    return Stack(
      alignment: Alignment.center,
      children: [
        RotationTransition(
          turns: spin,
          child: Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: [color, Colors.white, color, Colors.indigo, color],
              ),
              boxShadow: [
                BoxShadow(blurRadius: 16, color: color.withAlpha(100)),
              ],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}
