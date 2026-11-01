import 'dart:async';

import 'package:drift/native.dart';
import 'package:scurrigo/data/db/database.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/features/character/character.dart';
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
        child: const MaterialApp(home: FriendsScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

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

  testWidgets('1匹所持するとセットを表示しない。復元対象なしを表示する', (tester) async {
    final service = FakeStoreService()..owned = {'hamster', 'squirrel'};
    addTearDown(service.dispose);
    await pumpFriends(tester, service);
    expect(find.text('3匹セット'), findsNothing);
    service.owned = {'hamster'};
    await tester.tap(find.text('購入を復元'));
    await tester.pump();
    expect(find.text('復元できる購入はありませんでした'), findsOneWidget);
    expect(find.text('3匹セット'), findsOneWidget);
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
      await tester.tap(find.text('価格:squirrelで購入'));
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
    await tester.tap(find.text('3匹セット'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.ensureVisible(find.text('価格:setで購入'));
    await tester.tap(find.text('価格:setで購入'));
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
    await tester.tap(find.text('価格:squirrelで購入'));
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
    expect(find.text('価格:squirrelで購入'), findsNothing);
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
