import 'package:flutter/material.dart';
import 'package:anilux/main.dart' show Home;
import 'package:anilux/design.dart';
import 'package:anilux/account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await Supabase.initialize(
      url: 'https://test.example.org',
      publishableKey: 'test',
      authOptions: const FlutterAuthClientOptions(
        autoRefreshToken: false,
        detectSessionInUri: false,
      ),
    );
  });
  tearDownAll(() => Supabase.instance.dispose());
  testWidgets('Guest navigation under network errors', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 600));
    await t.pumpWidget(MaterialApp(theme: theme, home: Home(prefs)));
    Future<void> tick() async {
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    await tick();
    final order = ['Главная', 'Каталог', 'Меню', 'Мой список', 'Расписание'];
    final points = order
        .map(
          (name) => t
              .getCenter(
                find.descendant(
                  of: find.byType(LuxBar),
                  matching: find.text(name),
                ),
              )
              .dx,
        )
        .toList();
    expect(points, orderedEquals([...points]..sort()));
    for (final label in [
      'Каталог',
      'Расписание',
      'Мой список',
      'Меню',
      'Главная',
    ]) {
      await t.tap(
        find.descendant(of: find.byType(LuxBar), matching: find.text(label)),
      );
      await tick();
      if (label == 'Меню') {
        await t.ensureVisible(find.text('Моё'));
        await t.tap(find.text('Моё'));
        await tick();
        await t.ensureVisible(find.text('Профиль').last);
        await t.tap(find.text('Профиль').last);
        await tick();
      }
    }
    await t.pumpWidget(MaterialApp(theme: theme, home: const AccountPage()));
    await tick();
    expect(find.text('Войти'), findsWidgets);
    await t.tap(find.text('Забыли пароль?'));
    await tick();
    expect(find.text('Введите почту аккаунта'), findsOneWidget);
    await t.ensureVisible(find.text('Регистрация'));
    await t.tap(find.text('Регистрация'));
    await tick();
    expect(find.text('Создать аккаунт'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await tick();
    expect(t.takeException(), isNull);
  });
}
