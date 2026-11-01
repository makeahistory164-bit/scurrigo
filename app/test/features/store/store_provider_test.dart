import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/db/database.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/data/repository/settings_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/store/store_provider.dart';
import 'package:scurrigo/features/store/store_service.dart';

import 'fake_store_service.dart';

void main() {
  test('単品とセットはactive entitlementだけで所持を解決する', () {
    expect(ownedFromEntitlements(['squirrel', 'unrelated']), {
      'hamster',
      'squirrel',
    });
    expect(ownedFromEntitlements(friendIds), {'hamster', ...friendIds});
    expect(ownedFromEntitlements([]), {'hamster'});
    expect(shouldShowFriendSet({'hamster'}), isTrue);
    for (final id in friendIds) {
      expect(shouldShowFriendSet({'hamster', id}), isFalse);
    }
  });

  late FakeStoreService service;
  late ProviderContainer container;
  late AppDatabase database;
  setUp(() {
    service = FakeStoreService();
    database = AppDatabase(executor: NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        storeServiceProvider.overrideWithValue(service),
        appDatabaseProvider.overrideWithValue(database),
        characterChangesLockedProvider.overrideWithValue(false),
      ],
    );
  });
  tearDown(() async {
    container.dispose();
    service.dispose();
    await database.close();
  });

  test('返金の通知で所持が減り、選択値はハムスターへ解決される。過去RUNと名前は残る', () async {
    service.owned = {'hamster', 'squirrel'};
    final settings = SettingsRepository(database);
    await settings.setCharacterName('くるみ', characterId: 'squirrel');
    await settings.selectCharacter('squirrel');
    await RunRepository(database)
        .createRun(id: 'prior', characterId: 'squirrel');
    final sub = container.listen(appSettingsProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(appSettingsProvider.future);
    container.read(storeProvider);
    await Future<void>.delayed(Duration.zero);
    expect(container.read(selectedCharacterProvider).id, 'squirrel');
    service.changes.add({'hamster'});
    expect(container.read(ownedCharactersProvider).map((c) => c.id), [
      'hamster',
    ]);
    expect(container.read(selectedCharacterProvider).id, 'hamster');
    expect(
      (await RunRepository(database).getRunDetails('prior'))!
          .summary
          .characterId,
      'squirrel',
    );
    expect((await settings.watchCharacterNames().first)['squirrel'], 'くるみ');
  });

  test('セット二重払いとRUN中の購入・選択を拒否する', () async {
    service.owned = {'hamster', 'hedgehog'};
    container.read(storeProvider);
    await Future<void>.delayed(Duration.zero);
    final result = await container
        .read(storeProvider.notifier)
        .purchase(
          const StoreProduct(id: '${productPrefix}set', displayPrice: '価格'),
        );
    expect(result, isNull);
    expect(service.purchaseCount, 0);
    container.updateOverrides([
      storeServiceProvider.overrideWithValue(service),
      appDatabaseProvider.overrideWithValue(database),
      characterChangesLockedProvider.overrideWithValue(true),
    ]);
    await container.read(storeProvider.notifier).select('hedgehog');
    expect(
      (await SettingsRepository(database).getSettings()).selectedCharacterId,
      'hamster',
    );
    expect(
      await container
          .read(storeProvider.notifier)
          .purchase(
            const StoreProduct(
              id: '${productPrefix}squirrel',
              displayPrice: '価格',
            ),
          ),
      isNull,
    );
  });

  test('RUNキャラの名前は選択中や所持状態に依存せず現在の名前を使う', () async {
    final repository = SettingsRepository(database);
    await repository.setCharacterName('ころ');
    await repository.setCharacterName('くるみ', characterId: 'squirrel');
    final subscription = container.listen(characterNamesProvider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(characterNamesProvider.future);
    expect(container.read(characterNameForProvider('squirrel')), 'くるみ');
    expect(container.read(characterNameForProvider('hedgehog')), 'ハリネズミ');
    expect(container.read(selectedCharacterProvider).id, 'hamster');
  });

  test('通信失敗時も取得済みの所持を保持する', () async {
    service.owned = {'hamster', 'squirrel'};
    container.read(storeProvider);
    await Future<void>.delayed(Duration.zero);
    service.fail = true;
    await container.read(storeProvider.notifier).refresh();
    expect(container.read(storeProvider).failed, isTrue);
    expect(container.read(storeProvider).owned, {'hamster', 'squirrel'});
  });
}
