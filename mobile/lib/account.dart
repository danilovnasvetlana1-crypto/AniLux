import 'member.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> connectAccount() async {
  await Supabase.initialize(
    url: 'https://fpezsrqxcvrpmsoawzem.supabase.co',
    publishableKey: 'sb_publishable_IcA5NQZ9n7caaKbRjgBnwQ_syY05DnB',
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: false),
  );
}

class AccountButton extends StatelessWidget {
  final bool compact;
  const AccountButton({super.key, this.compact = false});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: member,
      builder: (context, m, _) {
        void open() => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AccountPage()),
        );
        if (compact)
          return TextButton(
            onPressed: open,
            child: m['avatar'] != null
                ? face(m['avatar'], 36)
                : const Text('Войти'),
          );
        if (m['nick'] != null) return banner(m, tap: open);
        return ListTile(
          onTap: open,
          title: const Text('Войти'),
          subtitle: const Text('Сохраняйте уровень и достижения'),
        );
      },
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController(), password = TextEditingController();
  final auth = Supabase.instance.client.auth;
  bool register = false, busy = false;
  String message = '';
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit(bool logout) async {
    setState(() {
      busy = true;
      message = '';
    });
    try {
      if (logout) {
        await auth.signOut(scope: SignOutScope.local);
      } else if (register) {
        final result = await auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
        if (result.session == null) {
          message = 'Проверьте почту и подтвердите адрес, затем войдите.';
          register = false;
          password.clear();
          return;
        }
      } else {
        await auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    } on AuthException catch (e) {
      message = switch (e.code) {
        'invalid_credentials' => 'Проверьте почту и пароль.',
        'email_not_confirmed' => 'Подтвердите почту по ссылке из письма.',
        'weak_password' => 'Выберите более сложный пароль.',
        'over_email_send_rate_limit' => 'Попробуйте отправить письмо позже.',
        _ => 'Проверьте данные и повторите попытку.',
      };
    } catch (_) {
      message = 'Не удалось подключиться. Проверьте интернет.';
    } finally {
      if (mounted)
        setState(() {
          busy = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          if (user != null) ...[
            if (member.value['nick'] != null) ...[
              banner(member.value),
              FilledButton.tonal(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => Editor(member.value)),
                  );
                  if (mounted) setState(() {});
                },
                child: const Text('Изменить профиль'),
              ),
              TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const Awards()),
                ),
                child: const Text('Достижения и уровень'),
              ),
            ],
            Text(user.email ?? 'Аккаунт'),
          ] else ...[
            if (register)
              const Text(
                'После подтверждения почты войдите и укажите ник. Описание и аватар можно добавить позже.',
              ),
            TextField(
              controller: email,
              enabled: !busy,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Электронная почта'),
            ),
            TextField(
              controller: password,
              enabled: !busy,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Пароль'),
            ),
          ],
          const SizedBox(height: 22),
          if (message.isNotEmpty) Text(message),
          FilledButton(
            onPressed: busy ? null : () => submit(user != null),
            child: Text(
              busy
                  ? 'Подождите…'
                  : user != null
                  ? 'Выйти на этом устройстве'
                  : register
                  ? 'Создать аккаунт'
                  : 'Войти',
            ),
          ),
          if (user == null)
            TextButton(
              onPressed: busy
                  ? null
                  : () => setState(() {
                      register = !register;
                      message = '';
                    }),
              child: Text(register ? 'Уже есть аккаунт' : 'Регистрация'),
            ),
          const Text(
            'Список, история и монеты хранятся на устройстве и общие для всех аккаунтов на нём.',
          ),
        ],
      ),
    );
  }
}
