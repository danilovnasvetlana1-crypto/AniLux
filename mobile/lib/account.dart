import 'member.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> connectAccount() async {
  await Supabase.initialize(
    url: 'https://fpezsrqxcvrpmsoawzem.supabase.co',
    publishableKey: 'sb_publishable_IcA5NQZ9n7caaKbRjgBnwQ_syY05DnB',
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: true),
  );
  db.auth.onAuthStateChange.listen((state) {
    if (state.event == AuthChangeEvent.passwordRecovery) {
      recoveryPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showRecovery();
      });
      WidgetsBinding.instance.scheduleFrame();
    }
  }, onError: (_) {});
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
  static const googleReady = bool.fromEnvironment('ANILUX_GOOGLE');
  Future<void> google() async {
    try {
      final ok = await auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.anilux.mobile://auth/',
      );
      if (!ok) throw StateError('OAuth');
    } catch (_) {
      if (mounted)
        setState(
          () => message =
              'Не удалось открыть Google. Используйте электронную почту.',
        );
    }
  }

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
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PasswordPage()),
              ),
              child: const Text('Изменить пароль'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await auth.signOut(scope: SignOutScope.others);
                  if (mounted)
                    setState(() => message = 'Другие сеансы завершены');
                } catch (_) {
                  if (mounted) setState(() => message = 'Попробуйте позже');
                }
              },
              child: const Text('Выйти на других устройствах'),
            ),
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
          if (user == null && !register)
            TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      final address = email.text.trim();
                      if (!address.contains('@')) {
                        setState(() => message = 'Введите почту аккаунта');
                        return;
                      }
                      setState(() => busy = true);
                      try {
                        await auth.resetPasswordForEmail(
                          address,
                          redirectTo: 'io.anilux.mobile://recovery/',
                        );
                        if (mounted)
                          setState(
                            () => message =
                                'Если почта зарегистрирована, откройте ссылку из письма на этом устройстве.',
                          );
                      } catch (_) {
                        if (mounted)
                          setState(
                            () => message =
                                'Не удалось запросить письмо. Попробуйте позже.',
                          );
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: const Text('Забыли пароль?'),
            ),
          if (user == null && googleReady)
            OutlinedButton.icon(
              onPressed: busy ? null : google,
              icon: const Icon(Icons.login),
              label: const Text('Войти через Google'),
            ),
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
            'Список, история и позиции просмотра синхронизируются после входа. У гостя данные остаются на устройстве. Монеты общие для этого устройства.',
          ),
        ],
      ),
    );
  }
}

final appNavigation = GlobalKey<NavigatorState>();
bool recoveryPending = false;
void showRecovery() {
  if (!recoveryPending || appNavigation.currentState == null) return;
  recoveryPending = false;
  appNavigation.currentState!.push(
    MaterialPageRoute(builder: (_) => const PasswordPage()),
  );
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPage();
}

class _PasswordPage extends State<PasswordPage> {
  final pass = TextEditingController(), again = TextEditingController();
  String error = '';
  bool busy = false;
  @override
  void dispose() {
    pass.dispose();
    again.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (pass.text != again.text || pass.text.length < 8) {
      setState(
        () => error = 'Пароли должны совпадать и содержать от 8 символов',
      );
      return;
    }
    setState(() => busy = true);
    try {
      await db.auth.updateUser(UserAttributes(password: pass.text));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Пароль изменён')));
      Navigator.popUntil(context, (r) => r.isFirst);
    } catch (_) {
      if (mounted)
        setState(() {
          busy = false;
          error = 'Попробуйте другой пароль или запросите новую ссылку.';
        });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новый пароль')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        TextField(
          controller: pass,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Новый пароль'),
        ),
        TextField(
          controller: again,
          obscureText: true,
          decoration: const InputDecoration(labelText: 'Повторите пароль'),
        ),
        Text(error),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Сохранить пароль'),
        ),
      ],
    ),
  );
}
