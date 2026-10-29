import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/onboarding/onboarding_screen.dart';
import 'package:scurrigo/ui/theme.dart';

void main() {
  group('初回の名前づけ', () {
    late AppDatabase database;
    late ProviderContainer container;

    setUp(() {
      database = AppDatabase(executor: NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(database)],
      );
    });

    Future<void> pumpGate(WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildScurrigoTheme(Brightness.light),
            home: const OnboardingGate(),
          ),
        ),
      );
      await _settle(tester);
    }

    Future<void> tearDownTree(WidgetTester tester) async {
      // drift の監視ストリームを閉じる後始末を、実時間で済ませてから終える。
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        container.dispose();
        await database.close();
      });
      await tester.pump(const Duration(milliseconds: 10));
    }

    testWidgets('名前をつけると保存され、位置情報の説明へ進む', (tester) async {
      await pumpGate(tester);

      expect(find.text('はじめまして！'), findsOneWidget);
      // 空のうちは決定できない。
      await tester.tap(find.text('名前をつける'));
      await _settle(tester);
      expect(find.text('はじめまして！'), findsOneWidget);

      await tester.enterText(find.byType(CupertinoTextField), '  ころ  ');
      await _settle(tester);
      expect(find.text('「ころ」にする'), findsOneWidget);

      await tester.tap(find.text('「ころ」にする'));
      await _settle(tester);

      final settings = await tester.runAsync(
        () => SettingsRepository(database).getSettings(),
      );
      expect(settings!.characterName, 'ころ');
      expect(settings.onboardingCompletedAt, isNull);
      expect(find.text('位置情報の使い方'), findsOneWidget);
      expect(find.textContaining('「ころ」のREPLAY'), findsOneWidget);
      expect(container.read(characterNameProvider), 'ころ');

      await tearDownTree(tester);
    });

    testWidgets('候補をタップすると入力欄に入る', (tester) async {
      await pumpGate(tester);

      await tester.tap(find.text('もち'));
      await _settle(tester);

      expect(find.text('「もち」にする'), findsOneWidget);
      final field = tester.widget<CupertinoTextField>(
        find.byType(CupertinoTextField),
      );
      expect(field.controller!.text, 'もち');

      await tearDownTree(tester);
    });

    testWidgets('名前が12文字を超えて入力されない', (tester) async {
      await pumpGate(tester);

      await tester.enterText(
        find.byType(CupertinoTextField),
        'あいうえおかきくけこさしすせそ',
      );
      await _settle(tester);

      final field = tester.widget<CupertinoTextField>(
        find.byType(CupertinoTextField),
      );
      expect(field.controller!.text.characters.length, CharacterName.maxLength);

      await tearDownTree(tester);
    });
  });

  test('CharacterName.isValid は空白だけと長すぎる名前を弾く', () {
    expect(CharacterName.isValid('ハム太'), isTrue);
    expect(CharacterName.isValid('   '), isFalse);
    expect(CharacterName.isValid(''), isFalse);
    expect(CharacterName.isValid('あ' * 12), isTrue);
    expect(CharacterName.isValid('あ' * 13), isFalse);
    // 絵文字は見た目の1文字で数える。
    expect(CharacterName.isValid('🐹' * 12), isTrue);
  });
}

/// DBの読み書きは実時間で進めつつ、画面を描き直す。
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}
