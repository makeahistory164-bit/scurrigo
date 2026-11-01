import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import 'hamster_art.dart';
import 'pixel_sprite.dart';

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

  /// 初回リリースはハムスターのみ。追加はここに並べる。
  static final List<Character> all = <Character>[hamster];

  static Character byId(String? id) {
    for (final character in all) {
      if (character.id == id) {
        return character;
      }
    }
    return hamster;
  }
}

/// 表示中のキャラクター。
///
/// 選択機能はキャラクターが2匹目になった時点で入れる。そのとき
/// `runs` に `character_id` 列を足せば、過去のRUNは既定で
/// ハムスター扱いになり、移行はそれだけで済む。
final selectedCharacterProvider = Provider<Character>(
  (ref) => CharacterCatalog.hamster,
);

/// 所有中の子。課金導入時にはここで所有状態を反映する。
final ownedCharactersProvider = Provider<List<Character>>(
  (ref) => [CharacterCatalog.hamster],
);

/// 利用者がつけた名前の決まりごと。
class CharacterName {
  const CharacterName._();

  /// 画面の見出しや吹き出しに収まる長さ（書記素＝見た目の1文字で数える）。
  static const int maxLength = 12;

  /// 名前の候補。思いつかない人のための例。
  static const List<String> suggestions = ['ハム太', 'もち', 'きなこ', 'ころ', 'だいふく'];

  static bool isValid(String name) {
    final trimmed = name.trim();
    return trimmed.isNotEmpty && trimmed.characters.length <= maxLength;
  }
}

/// 画面に出すキャラクターの名前。名前が未設定ならキャラクター名で代用する。
final characterNameProvider = Provider<String>((ref) {
  final custom = ref.watch(appSettingsProvider).valueOrNull?.characterName;
  if (custom != null && custom.isNotEmpty) {
    return custom;
  }
  return ref.watch(selectedCharacterProvider).name;
});
