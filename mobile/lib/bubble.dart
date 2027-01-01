import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'design.dart';
import 'member.dart';

String tag(Member row) => '@${row["handle"] ?? "lux_${row["place"]}"}';
String stamp(String? value) {
  final date = DateTime.tryParse(value ?? '')?.toLocal();
  if (date == null) return '';
  String pad(int x) => x.toString().padLeft(2, '0');
  return '${DateUtils.isSameDay(date, DateTime.now()) ? "" : "${pad(date.day)}.${pad(date.month)}  "}${pad(date.hour)}:${pad(date.minute)}';
}

Widget monogram(Member row) {
  final name = (row['nick'] ?? '?').toString().trim();
  return CircleAvatar(
    backgroundColor: const [
      Color(0xff963954),
      Color(0xff4c438b),
      Color(0xff136262),
      Color(0xff975328),
    ][(row['place'] as int) % 4],
    child: Text(
      name.isEmpty ? '?' : name.characters.first.toUpperCase(),
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );
}

class Bubble extends StatelessWidget {
  final Member row;
  final TextEditingController input;
  final int limit;
  final VoidCallback more;
  const Bubble(this.row, this.input, this.more, {super.key, this.limit = 400});
  @override
  Widget build(BuildContext context) {
    final mine = row['mine'] == true;
    final text = row['body'] as String;
    void reply() {
      final prefix = '${tag(row)} ';
      if (input.text.startsWith(prefix)) return;
      input.text = (prefix + input.text).characters.take(limit).toString();
      input.selection = TextSelection.collapsed(offset: input.text.length);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[monogram(row), const SizedBox(width: 7)],
          Flexible(
            child: GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Текст скопирован')),
                );
              },
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .75,
                ),
                padding: const EdgeInsets.fromLTRB(14, 9, 12, 8),
                decoration: BoxDecoration(
                  color: mine ? const Color(0xff204e86) : panel,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(mine ? 20 : 5),
                    bottomRight: Radius.circular(mine ? 5 : 20),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!mine)
                      InkWell(
                        onTap: reply,
                        child: Text(
                          '${row["nick"]}  ${tag(row)}',
                          style: const TextStyle(
                            color: lilac,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    Text.rich(
                      TextSpan(
                        children: [
                          for (final part in RegExp(
                            r'@[A-Za-z0-9_]+|[^@]+|@',
                          ).allMatches(text))
                            TextSpan(
                              text: part.group(0),
                              style: part.group(0)!.startsWith('@')
                                  ? const TextStyle(
                                      color: Color(0xffffbdc7),
                                      fontWeight: FontWeight.bold,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                      style: const TextStyle(fontSize: 16, height: 1.35),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      children: [
                        Text(stamp(row['sent']), style: secondaryLabel),
                        if (!mine) ...[
                          InkWell(
                            onTap: reply,
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.reply_rounded,
                                size: 18,
                                color: lilac,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: more,
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.more_horiz,
                                size: 18,
                                color: muted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
