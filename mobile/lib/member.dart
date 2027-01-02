import 'package:flutter/services.dart';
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
  Uint8List? bytes;
  final pixels = size <= 60 ? 192 : 384;
  if (key != null && int.tryParse(key) == null) {
    try {
      bytes = base64Decode(key);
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
                cacheWidth: pixels,
                errorBuilder: (_, e, t) => fallback,
              )
            : Image.memory(
                bytes!,
                cacheWidth: pixels,
                fit: BoxFit.cover,
                errorBuilder: (_, e, t) => fallback,
              ),
      ),
    ),
  );
}

List<String> badges(Member m) => [
  'Зритель',
  'Новичок',
  if (m['days'] >= 3) 'Странник',
  if (m['seconds'] >= 3600) 'Киноман',
  if (m['days'] >= 14) 'Хранитель',
  if (points(m) >= 900) 'Звезда',
  if (points(m) >= 3000) 'Легенда',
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
String cleanHandle(String value) =>
    value.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
bool validHandle(String h, int place) =>
    RegExp(r'^[a-z][a-z0-9_]{2,23}$').hasMatch(h) &&
    (!h.startsWith('lux_') || h == 'lux_$place');

class Horizon extends CustomPainter {
  final int tone;
  Horizon(this.tone);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sun = Offset(w * .77, h * .4);
    final color = Color.lerp(Color(tones[tone]), const Color(0xffffbca6), .76)!;
    canvas.drawCircle(sun, 36, Paint()..color = color);
    final stars = Paint()..color = Colors.white70;
    for (int i = 1; i <= 32; i++) {
      canvas.drawCircle(
        Offset(w * ((i * 47) % 101) / 101, h * ((i * i * 23) % 97) / 136),
        i % 3 == 0 ? 1.3 : .6,
        stars,
      );
    }
    for (int i = 0; i < 3; i++) {
      final path = Path()..moveTo(0, h);
      for (int j = 0; j <= 14; j++) {
        path.lineTo(
          w * j / 14,
          h * (.31 + .13 * i + ((j * 29 + i * 13) % 17) / 60),
        );
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(
            Color(tones[tone]),
            const Color(0xff151527),
            .49 + .24 * i,
          )!,
      );
    }
  }

  @override
  bool shouldRepaint(Horizon old) => tone != old.tone;
}

Widget banner(
  Member m, {
  Color? nickColor,
  VoidCallback? tap,
  ImageProvider? wall,
}) {
  final xp = points(m), title = badge(m), tone = m['theme'] as int;
  Widget stat(String a, String b) => Expanded(
    child: Column(
      children: [
        FittedBox(
          child: Text(
            a,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        Text(b, style: const TextStyle(fontSize: 11, color: Colors.white60)),
      ],
    ),
  );
  return Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      color: const Color(0xff17172a),
      border: Border.all(color: Colors.white12),
    ),
    child: Column(
      children: [
        SizedBox(
          height: 182,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned.fill(
                bottom: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [const Color(0xff16112f), Color(tones[tone])],
                    ),
                    image: wall == null
                        ? null
                        : DecorationImage(image: wall, fit: BoxFit.cover),
                  ),
                  child: wall == null
                      ? CustomPaint(painter: Horizon(tone))
                      : null,
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      '№ ${m["place"]}',
                      style: const TextStyle(fontFamily: 'Mono', fontSize: 11),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 5,
                child: InkWell(
                  onTap: tap,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AvatarRing(m['frame'] ?? 0, face(m['avatar'], 96)),
                      if (tap != null)
                        const Positioned(
                          right: 0,
                          bottom: 0,
                          child: CircleAvatar(
                            radius: 15,
                            backgroundColor: Color(0xffb53959),
                            child: Icon(
                              Icons.edit,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(
            children: [
              Text(
                m['nick'] ?? 'Ваш профиль',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: nickColor,
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  fontSize: 21,
                ),
              ),
              InkWell(
                onTap: () async {
                  await Clipboard.setData(
                    ClipboardData(
                      text: '@${m["handle"] ?? "lux_${m["place"]}"}',
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    '@${m["handle"] ?? "lux_${m["place"]}"}',
                    style: const TextStyle(
                      fontFamily: 'Mono',
                      fontSize: 13,
                      color: Color(0xffffa2a4),
                    ),
                  ),
                ),
              ),
              if (title != 'Без титула')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: title == 'Олд' ? Colors.amber : Colors.white24,
                    ),
                    color: Colors.white.withAlpha(10),
                  ),
                  child: IconTheme(
                    data: IconThemeData(
                      size: 14,
                      color: title == 'Олд'
                          ? Colors.amberAccent
                          : const Color(0xffe2ccff),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.ac_unit),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: title == 'Олд'
                                  ? Colors.amberAccent
                                  : const Color(0xffe2ccff),
                              shadows: [
                                Shadow(
                                  color: title == 'Олд'
                                      ? Colors.orange
                                      : Colors.deepPurpleAccent,
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.ac_unit),
                      ],
                    ),
                  ),
                ),
              if (m['bio'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(m['bio'], textAlign: TextAlign.center),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  stat('${1 + xp ~/ 100}', 'Уровень'),
                  stat(
                    '${m["seconds"] ~/ 3600} ч ${m["seconds"] ~/ 60 % 60} м',
                    'Просмотр',
                  ),
                  stat('${m["days"]}', 'Дней входа'),
                ],
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: xp % 100 / 100,
                minHeight: 6,
                borderRadius: BorderRadius.circular(10),
                color: const Color(0xffff858c),
                backgroundColor: Colors.white12,
              ),
              const SizedBox(height: 6),
              Text(
                '${xp % 100} / 100 XP   ·   до следующего уровня ${100 - xp % 100} XP',
                style: const TextStyle(fontSize: 11, color: Colors.white70),
              ),
            ],
          ),
        ),
      ],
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
  int page = 0;
  late final handle = TextEditingController(
    text: widget.data['handle'] ?? 'lux_${widget.data["place"]}',
  );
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
    handle.dispose();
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
    'handle': cleanHandle(handle.text),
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
    if (!validHandle(fields['handle'], widget.data['place'])) {
      page = 0;
      setState(
        () => error =
            'Юзернейм от 3 до 24 символов. Начните с латинской буквы, далее буквы, цифры или _. Префикс lux_ зарезервирован.',
      );
      return;
    }
    final name = nick.text.trim();
    if (name.characters.length < 2 ||
        name.runes.length > 24 ||
        bio.text.trim().runes.length > 180) {
      page = 0;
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
              ? 'Ник или @юзернейм уже занят. Выберите другой.'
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, label) in ['Профиль', 'Аватар', 'Стиль'].indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 6, bottom: 10),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(label),
                      selected: page == i,
                      onSelected: (_) {
                        FocusScope.of(context).unfocus();
                        setState(() => page = i);
                      },
                    ),
                  ),
              ],
            ),
          ),
          banner({
            ...widget.data,
            ...draft,
            if (nick.text.trim().isEmpty) 'nick': 'Ваш ник',
          }),
          const SizedBox(height: 16),
          if (page == 0) ...[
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
              controller: handle,
              maxLength: 24,
              inputFormatters: [FilteringTextInputFormatter.deny('@')],
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                prefixText: '@',
                labelText: 'Юзернейм',
                helperText: '3–24 символа · a–z, 0–9 и _',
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
          ] else if (page == 1) ...[
            const Text(
              'Аватар',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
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
            const Text(
              'Рамка аватара',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (int i = 0; i < 8; i++)
                  ChoiceChip(
                    label: Text(
                      [
                        'Ирис',
                        'Сакура',
                        'Лёд',
                        'Солнце',
                        'Мята',
                        'Затмение',
                        'Аврора',
                        'Пламя',
                      ][i],
                    ),
                    selected: frame == i,
                    onSelected: (_) => setState(() => frame = i),
                  ),
              ],
            ),
          ] else ...[
            const Text(
              'Титул',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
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
            const Text(
              'Странник за 3 дня входа · Киноман за 1 час просмотра · Хранитель за 14 дней входа\nСэнпай с уровня 5 · Звезда с 10 · Мастер с 16 · Легенда с 31',
            ),
          ],
          const SizedBox(height: 12),
          if (page == 0)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Показывать профиль зрителям'),
              subtitle: const Text(
                'Открывает поиск по @юзернейму, фото, описание, титул, статистику и лайки. Ник и @юзернейм видны в чатах независимо от настройки.',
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

class Awards extends StatefulWidget {
  final List<(String, int, int, String)> local;
  final bool levels;
  final VoidCallback? login;
  final bool startLocal;
  const Awards({
    super.key,
    this.local = const [],
    this.startLocal = false,
    this.levels = false,
    this.login,
  });
  @override
  State<Awards> createState() => _AwardsState();
}

class _AwardsState extends State<Awards> {
  int filter = 0;
  late bool device = widget.startLocal;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.levels ? 'Уровни' : 'Достижения')),
    body: SafeArea(
      child: ValueListenableBuilder(
        valueListenable: member,
        builder: (context, m, _) {
          final signed =
              m['id'] != null && m['seconds'] is int && m['days'] is int;
          final local = !signed || device;
          final goals = local
              ? widget.local
              : milestones(
                  m,
                ).where((g) => !widget.levels || g.$4 == 'ур.').toList();
          if (goals.isEmpty)
            return const Center(
              child: Text('Войдите в профиль для учёта прогресса'),
            );
          final count = goals.where((g) => g.$2 >= g.$3).length;
          final shown = goals
              .where((g) => filter == 0 || (g.$2 >= g.$3) == (filter == 1))
              .toList();
          final xp = signed ? points(m) : 0;
          final light = Theme.of(context).brightness == Brightness.light;
          final accent = light
              ? const Color(0xff155aad)
              : const Color(0xff92eaff);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xff134979), Color(0xff242059)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0x779beaff)),
                ),
                child: DefaultTextStyle(
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.45,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: Color(0xffffd573),
                            size: 32,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              local
                                  ? 'Мои открытия'
                                  : 'Уровень ${xp ~/ 100 + 1}',
                              style: const TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LinearProgressIndicator(
                        value: local ? count / goals.length : xp % 100 / 100,
                        color: const Color(0xff87edff),
                        backgroundColor: Colors.white24,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      const SizedBox(height: 10),
                      Text('Открыто $count из ${goals.length}'),
                      Text(
                        local
                            ? 'Прогресс на этом устройстве'
                            : '$xp XP · до следующего уровня ${100 - xp % 100} XP',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (signed && !widget.levels && widget.local.isNotEmpty)
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Профиль')),
                    ButtonSegment(value: true, label: Text('Устройство')),
                  ],
                  selected: {device},
                  onSelectionChanged: (s) => setState(() {
                    device = s.first;
                    filter = 0;
                  }),
                ),
              if (!signed && widget.login != null)
                TextButton.icon(
                  onPressed: widget.login,
                  icon: const Icon(Icons.login),
                  label: const Text('Войти для учёта времени и уровня'),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  local
                      ? 'Опыт заданий идёт в боевой пропуск. Прогресс коллекции зависит от её текущего состава.'
                      : '+5 XP за минуту просмотра · +10 XP за день входа (UTC)',
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final entry in const [
                    'Все',
                    'Открыты',
                    'В процессе',
                  ].indexed)
                    ChoiceChip(
                      showCheckmark: false,
                      label: Text(entry.$2),
                      selected: filter == entry.$1,
                      onSelected: (_) => setState(() => filter = entry.$1),
                    ),
                ],
              ),
              if (shown.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    filter == 1
                        ? 'Пока нет открытых достижений'
                        : 'Все достижения открыты!',
                    textAlign: TextAlign.center,
                  ),
                ),
              for (final g in shown)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: light ? Colors.white : const Color(0xff112644),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: accent.withValues(alpha: .25)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        g.$2 >= g.$3
                            ? Icons.emoji_events_rounded
                            : Icons.ac_unit_rounded,
                        color: g.$2 >= g.$3
                            ? (light ? const Color(0xffac6300) : Colors.amber)
                            : accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              g.$1,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              '${g.$2.clamp(0, g.$3)} / ${g.$3} ${g.$4}',
                              style: TextStyle(color: accent),
                            ),
                            const SizedBox(height: 7),
                            LinearProgressIndicator(
                              value: (g.$2 / g.$3).clamp(0.0, 1.0),
                              color: accent,
                              backgroundColor: accent.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class WatchMeter {
  final clock = Stopwatch()..start();
  int? position, time;
  int pending = 0;
  int watchedMs = 0;
  void sample(int ms, bool playing, double speed) {
    final now = clock.elapsedMilliseconds;
    if (playing && time != null) {
      final delta = ms - position!, elapsed = now - time!;
      if (delta > 0 &&
          elapsed > 0 &&
          elapsed < 3000 &&
          delta <= elapsed * speed + 350) {
        final added = (delta / speed).round().clamp(0, elapsed);
        pending += added;
        watchedMs += added;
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
      Colors.tealAccent,
      const Color(0xffa19cff),
      const Color(0xff82eaff),
      const Color(0xffff634e),
      const Color(0xff83d5ff),
      const Color(0xffffa4c5),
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
        if (widget.frame >= 4)
          RotationTransition(
            turns: spin,
            child: CustomPaint(
              size: const Size.square(110),
              painter: Orbit(color, widget.frame),
            ),
          ),
        widget.child,
      ],
    );
  }
}

class Orbit extends CustomPainter {
  final Color color;
  final int kind;
  Orbit(this.color, this.kind);
  @override
  void paint(Canvas c, Size size) {
    c.translate(55, 55);
    final n = [12, 4, 8, 16, 12, 5][kind - 4];
    for (int i = 0; i < n; i++) {
      c.rotate(6.283185307 / n);
      final paint = Paint()..color = i.isEven ? color : Colors.white;
      if (kind == 5 || kind == 6 || kind == 8 || kind == 9) {
        c.drawPath(
          Path()
            ..moveTo(0, 59)
            ..lineTo(4, 52)
            ..lineTo(0, 48)
            ..lineTo(-4, 52)
            ..close(),
          paint,
        );
      } else {
        c.drawOval(
          Rect.fromCenter(
            center: const Offset(0, 53),
            width: kind == 7 ? 3 : 5,
            height: kind == 7 ? 11 : 5,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(Orbit old) => kind != old.kind;
}
