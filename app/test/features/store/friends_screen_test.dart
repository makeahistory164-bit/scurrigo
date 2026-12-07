import 'dart:async';

import 'package:drift/native.dart';
import 'package:scurrigo/data/db/database.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/character/character_view.dart';
import 'package:scurrigo/features/store/friends_screen.dart';
import 'package:scurrigo/features/store/revenuecat_store_service.dart';
import 'package:scurrigo/features/store/store_provider.dart';
import 'package:scurrigo/features/store/store_service.dart';

import 'fake_store_service.dart';

void main() {
  test('SDKキーが空なら初期化せずエラーを返す', () async {
    final service = RevenueCatStoreService(apiKey: '');
    await expectLater(service.initialize(), throwsA(isA<StoreUnavailable>()));
    service.dispose();
  });

  Future<void> pumpFriends(
    WidgetTester tester,
    FakeStoreService service, {
    bool locked = false,
    bool disableAnimations = false,
    Widget home = const FriendsScreen(),
    SettingsRepository? settingsRepository,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storeServiceProvider.overrideWithValue(service),
          if (settingsRepository != null)
            settingsRepositoryProvider.overrideWithValue(settingsRepository),
          characterChangesLockedProvider.overrideWithValue(locked),
          appSettingsProvider.overrideWith(
            (ref) => Stream.value(
              const AppSettings(
                onboardingCompletedAt: null,
                replayPlayCount: 0,
              ),
            ),
          ),
          characterNamesProvider.overrideWith((ref) => Stream.value(const {})),
        ],
        child: MaterialApp(
          home: home,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: disableAnimations),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  for (final disableAnimations in [false, true]) {
    testWidgets('セットの正面絵が順番に弾む（動きを無効: $disableAnimations）', (tester) async {
      final service = FakeStoreService();
      addTearDown(service.dispose);
      await pumpFriends(
        tester,
        service,
        disableAnimations: disableAnimations,
        home: const FriendPurchaseScreen(
          product: StoreProduct(
            id: '${productPrefix}set',
            displayPrice: '価格:set',
          ),
        ),
      );
      final fronts = find.byType(CharacterFront);
      expect(fronts, findsNWidgets(3));
      final initial = List.generate(3, (i) => tester.getTopLeft(fronts.at(i)));
      final names = List.generate(
        3,
        (i) => find.text(CharacterCatalog.byId(friendIds.elementAt(i)).name),
      );
      final namePositions = names.map(tester.getTopLeft).toList();
      final description = find.text('3匹がいっしょに、なかまになります');
      final descriptionPosition = tester.getTopLeft(description);

      // The helper has advanced 100 ms; the first hop peaks at 250 ms.
      for (var active = 0; active < 3; active++) {
        await tester.pump(Duration(milliseconds: active == 0 ? 150 : 250));
        for (var i = 0; i < 3; i++) {
          final position = tester.getTopLeft(fronts.at(i));
          final height = tester.getSize(fronts.at(i)).height;
          expect(position.dx, initial[i].dx);
          expect(
            position.dy,
            closeTo(
              initial[i].dy -
                  (!disableAnimations && i == active ? height * 0.03 : 0),
              0.001,
            ),
          );
          expect(tester.getTopLeft(names[i]), namePositions[i]);
        }
        expect(tester.getTopLeft(description), descriptionPosition);
      }
      await tester.pump(const Duration(milliseconds: 875));
      for (var i = 0; i < 3; i++) {
        expect(tester.getTopLeft(fronts.at(i)), initial[i]);
      }
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        tester.getTopLeft(fronts.first).dy,
        closeTo(
          initial.first.dy -
              (disableAnimations
                  ? 0
                  : tester.getSize(fronts.first).height * 0.03),
          0.001,
        ),
      );
      // Removing the screen also verifies that dispose cancels its timer.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('名前が未設定の子の副題は棒線にする', (tester) async {
    final service = FakeStoreService()..owned = {'hamster', 'squirrel'};
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    await tester.pump();
    expect(find.text('リス'), findsOneWidget);
    expect(find.text('ー'), findsOneWidget);
  });

  testWidgets('取得中の表示と常設の復元ボタン、取得失敗の表示', (tester) async {
    final service = FakeStoreService()
      ..productsCompleter = Completer<List<StoreProduct>>();
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(find.text('購入を復元'), findsOneWidget);
    service.productsCompleter!.completeError(const StoreUnavailable());
    await tester.pump();
    expect(find.text(storeFailureMessage), findsOneWidget);
    expect(find.text('購入を復元'), findsOneWidget);
  });

  testWidgets('商品が空でも既存の失敗表示で伝える', (tester) async {
    final products = Completer<List<StoreProduct>>()..complete([]);
    final service = FakeStoreService()..productsCompleter = products;
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    expect(find.text(storeFailureMessage), findsOneWidget);
    expect(find.textContaining('価格:'), findsNothing);
    expect(find.text('まだ出会っていません'), findsNWidgets(3));
  });

  testWidgets('一覧には価格を出さず、未購入の副題を表示する', (tester) async {
    final service = FakeStoreService();
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    expect(find.textContaining('価格:'), findsNothing);
    expect(find.text('まだ出会っていません'), findsNWidgets(3));
    expect(find.text('3匹ともお迎えする'), findsOneWidget);
  });

  for (final isSet in [false, true]) {
    testWidgets('お迎え画面の文言と価格、狭い画面での固定配置（セット: $isSet）', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.view.padding = const FakeViewPadding(bottom: 34);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final service = FakeStoreService();
      addTearDown(service.dispose);
      await pumpFriends(tester, service);
      final entry = find.text(isSet ? '3匹ともお迎えする' : 'リス');
      await tester.dragUntilVisible(
        entry,
        find.byType(ListView),
        const Offset(0, -120),
      );
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final button = find.widgetWithText(
        FilledButton,
        isSet ? '3匹ともお迎えする' : 'この子をお迎えする',
      );
      final price = find.text(isSet ? '価格:set' : '価格:squirrel');
      expect(button, findsOneWidget);
      expect(price, findsOneWidget);
      expect(
        tester.getTopLeft(price).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(button).dy),
      );
      expect(tester.getBottomLeft(price).dy, lessThanOrEqualTo(568 - 34));
      if (isSet) {
        final screen = find.byType(FriendPurchaseScreen);
        expect(
          find.descendant(of: screen, matching: find.byType(CharacterFront)),
          findsNWidgets(3),
        );
        expect(
          find.descendant(of: screen, matching: find.byType(CharacterRunner)),
          findsNothing,
        );
        for (final id in ['squirrel', 'hedgehog', 'guineapig']) {
          expect(
            find.descendant(
              of: screen,
              matching: find.text(CharacterCatalog.byId(id).name),
            ),
            findsOneWidget,
          );
        }
        expect(find.text('3匹がいっしょに、なかまになります'), findsOneWidget);
      }
      final buttonPosition = tester.getTopLeft(button);
      await tester.drag(
        isSet
            ? find.byType(SingleChildScrollView).last
            : find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.pump();
      expect(tester.getTopLeft(button), buttonPosition);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('1匹所持するとセットを表示しない。復元対象なしを表示する', (tester) async {
    final service = FakeStoreService()..owned = {'hamster', 'squirrel'};
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    expect(find.text('3匹ともお迎えする'), findsNothing);
    service.owned = {'hamster'};
    await tester.tap(find.text('購入を復元'));
    await tester.pump();
    expect(find.text('復元できる購入はありませんでした'), findsOneWidget);
    expect(find.text('3匹ともお迎えする'), findsOneWidget);
  });

  for (final outcome in [
    StorePurchaseStatus.cancelled,
    StorePurchaseStatus.pending,
    StorePurchaseStatus.purchased,
  ]) {
    testWidgets('購入結果 $outcome を反映する', (tester) async {
      final service = FakeStoreService()..outcome = outcome;
      addTearDown(service.dispose);
      await pumpFriends(tester, service);
      await tester.tap(find.text('リス'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('この子をお迎えする'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      if (outcome == StorePurchaseStatus.cancelled) {
        expect(find.text('なかま'), findsOneWidget);
        expect(find.text(storeFailureMessage), findsNothing);
      } else if (outcome == StorePurchaseStatus.pending) {
        expect(find.text('承認されると使えるようになります'), findsOneWidget);
      } else {
        expect(find.text('リスの名前'), findsOneWidget);
        expect(find.text('スキップ'), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('セット購入後は3匹を順に名づけ、スキップ後に選択して戻る', (tester) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = FakeStoreService();
    final database = AppDatabase(executor: NativeDatabase.memory());
    final settings = _RecordingSettingsRepository(database);
    addTearDown(service.dispose);
    addTearDown(database.close);
    await pumpFriends(tester, service, settingsRepository: settings);
    await tester.tap(find.text('3匹ともお迎えする'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.widgetWithText(FilledButton, '3匹ともお迎えする'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    for (final name in ['リス', 'ハリネズミ', 'モルモット']) {
      expect(find.text('$nameの名前'), findsOneWidget);
      await tester.tap(find.text('スキップ'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pump(const Duration(milliseconds: 400));
    expect(settings.selectedId, 'squirrel');
    expect(find.text('なかま'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('購入失敗を表示する', (tester) async {
    final service = FakeStoreService();
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    await tester.tap(find.text('リス'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    service.fail = true;
    await tester.tap(find.text('この子をお迎えする'));
    await tester.pump();
    // SnackBar は開いている Scaffold ごとに作られる。
    expect(find.text(storeFailureMessage), findsWidgets);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('RUN中は購入画面を開かない', (tester) async {
    final service = FakeStoreService();
    addTearDown(service.dispose);
    await pumpFriends(tester, service, locked: true);
    await tester.tap(find.text('リス'));
    await tester.pump();
    expect(find.text('この子をお迎えする'), findsNothing);
    expect(service.purchaseCount, 0);
  });
}

class _RecordingSettingsRepository extends SettingsRepository {
  _RecordingSettingsRepository(super.database);
  String? selectedId;
  @override
  Future<void> selectCharacter(String characterId) async {
    selectedId = characterId;
  }
}
