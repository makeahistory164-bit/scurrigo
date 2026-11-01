import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'character.dart';
import 'pixel_sprite.dart';

/// 向きを持たない場所で使う、正面を向いたキャラクター。
class CharacterFront extends ConsumerWidget {
  const CharacterFront({super.key, this.size = 44, this.characterId});

  final String? characterId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final character = characterId == null
        ? ref.watch(selectedCharacterProvider)
        : CharacterCatalog.byId(characterId);
    return PixelSpriteView(sprite: character.front, size: size);
  }
}

/// 進行方向を持つ場所で使う、横向きに走るキャラクター。
///
/// [frame] は走行アニメの番号。範囲外の値は自動で折り返す。
class CharacterRunner extends ConsumerWidget {
  const CharacterRunner({
    super.key,
    this.characterId,
    this.size = 44,
    this.frame = 0,
    this.facingRight = true,
  });

  final String? characterId;
  final double size;
  final int frame;
  final bool facingRight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final character = characterId == null
        ? ref.watch(selectedCharacterProvider)
        : CharacterCatalog.byId(characterId);
    return PixelSpriteView(
      sprite: character.runFrame(frame),
      size: size,
      flipHorizontally: !facingRight,
    );
  }
}
