import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import 'hamster_art.dart';
import 'squirrel_art.dart';
import 'hedgehog_art.dart';
import 'guinea_pig_art.dart';
import 'pixel_sprite.dart';
import '../store/store_provider.dart';

/// アプリに登場する1匹分の絵。
///
/// ハリネズミやモルモットを足すときは、`<Name>Art` を1ファイル追加して
/// [CharacterCatalog.all] に並べるだけでよい。呼び出し側は触らない。
class Character {
  const Character({
    required this.id,
    required this.name,
    required this.front,
    required this.runFrames,
  });

  /// 保存や設定で使う不変の識別子。表示名を変えてもこれは変えない。
  final String id;

  final String name;

  /// 向きを持たない場所（ホーム・サマリー・アイコン）で使う正面の絵。
  final PixelSprite front;

  /// 進行方向を持つ場所（RUN REPLAY・カード）で使う横向きの連番。
  final List<PixelSprite> runFrames;

  PixelSprite runFrame(int index) =>
      runFrames[index.remainder(runFrames.length).abs()];
}

class CharacterCatalog {
  const CharacterCatalog._();

  static final Character hamster = Character(
    id: 'hamster',
    name: 'ハムスター',
    front: HamsterArt.front,
    runFrames: HamsterArt.run,
  );

  static final squirrel = Character(
    id: 'squirrel',
    name: 'リス',
    front: SquirrelArt.front,
    runFrames: SquirrelArt.run,
  );
  static final hedgehog = Character(
    id: 'hedgehog',
    name: 'ハリネズミ',
    front: HedgehogArt.front,
    runFrames: HedgehogArt.run,
  );
  static final guineaPig = Character(
    id: 'guineapig',
    name: 'モルモット',
    front: GuineaPigArt.front,
    runFrames: GuineaPigArt.run,
  );

  static final List<Character> all = <Character>[
    hamster,
    squirrel,
    hedgehog,
    guineaPig,
  ];

  static Character byId(String? id) {
    for (final character in all) {
      if (character.id == id) {
        return character;
      }
    }
    return hamster;
  }
}

/// 設定された所持キャラ。未購入・返金済みならハムスター。
final selectedCharacterProvider = Provider<Character>((ref) {
  final id = ref.watch(appSettingsProvider).valueOrNull?.selectedCharacterId;
  final owned = ref.watch(ownedCharactersProvider);
  return owned.any((c) => c.id == id)
      ? CharacterCatalog.byId(id)
      : CharacterCatalog.hamster;
});

/// RevenueCat の entitlement から解決した所持キャラ。
final ownedCharactersProvider = Provider<List<Character>>((ref) {
  final owned = ref.watch(storeProvider).owned;
  return CharacterCatalog.all.where((c) => owned.contains(c.id)).toList();
});

/// 利用者がつけた名前の決まりごと。
class CharacterName {
  const CharacterName._();

  /// 画面の見出しや吹き出しに収まる長さ（書記素＝見た目の1文字で数える）。
  static const int maxLength = 12;

  /// 名前の候補。思いつかない人のための例。
  static const List<String> suggestions = ['ハム太', 'もち', 'きなこ', 'ころ', 'だいふく'];

  static List<String> forCharacter(String id) => switch (id) {
    'squirrel' => ['くるみ', 'どんぐり', 'しま', 'こはく', 'りすけ'],
    'hedgehog' => ['はり', 'つん', 'まろん', 'はりまる', 'ぽん'],
    'guineapig' => ['もる', 'もこ', 'ぷい', 'こむぎ', 'もる太'],
    _ => suggestions,
  };

  static bool isValid(String name) {
    final trimmed = name.trim();
    return trimmed.isNotEmpty && trimmed.characters.length <= maxLength;
  }
}

/// 画面に出すキャラクターの名前。名前が未設定ならキャラクター名で代用する。
final characterNameProvider = Provider<String>((ref) {
  return ref.watch(
    characterNameForProvider(ref.watch(selectedCharacterProvider).id),
  );
});

final characterNamesProvider = StreamProvider<Map<String, String>>(
  (ref) => ref.watch(settingsRepositoryProvider).watchCharacterNames(),
);

final characterNameForProvider = Provider.family<String, String>((ref, id) {
  final custom =
      ref.watch(characterNamesProvider).valueOrNull?[id] ??
      (id == 'hamster'
          ? ref.watch(appSettingsProvider).valueOrNull?.characterName
          : null);
  if (custom != null && custom.isNotEmpty) {
    return custom;
  }
  return CharacterCatalog.byId(id).name;
});
