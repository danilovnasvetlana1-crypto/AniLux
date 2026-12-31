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
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, state) {
        final email = auth.currentUser?.email;
        void open() => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AccountPage()),
        );
        if (compact)
          return TextButton(
            onPressed: open,
            child: Text(email == null ? 'Войти' : 'Профиль'),
          );
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(
            radius: 25,
            backgroundColor: Color(0xff8853c1),
            child: Icon(Icons.person_outline),
          ),
          title: Text(email ?? 'Войти', overflow: TextOverflow.ellipsis),
          subtitle: Text(
            email == null ? 'Вход или регистрация' : 'Управление аккаунтом',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: open,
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
      if (mounted) Navigator.pop(context);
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
          if (user != null)
            Text(user.email ?? 'Аккаунт')
          else ...[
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
            'Список, история и награды хранятся на устройстве и общие для всех аккаунтов на нём.',
          ),
        ],
      ),
    );
  }
}
