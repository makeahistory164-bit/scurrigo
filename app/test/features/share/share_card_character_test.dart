import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/character/pixel_sprite.dart';
import 'package:scurrigo/features/share/share_card.dart';
import 'package:scurrigo/features/share/share_options.dart';

void main() {
  testWidgets('選択中がハムスターでも、過去のリスのRUNはリスで共有する', (tester) async {
    final details = RunDetails(
      summary: RunSummary(
        id: 'old',
        startedAt: DateTime(2026),
        finishedAt: DateTime(2026),
        duration: const Duration(minutes: 10),
        distanceMeters: 1000,
        avgPaceSecondsPerKm: 600,
        weather: null,
        thumbnailPath: null,
        status: 'completed',
        characterId: 'squirrel',
      ),
      routePoints: const [],
      simplifiedPoints: const [],
      simplifiedSegments: const [],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          selectedCharacterProvider.overrideWithValue(CharacterCatalog.hamster),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ShareCard(
              details: details,
              segments: const [],
              characterName: 'くるみ',
              badges: const [],
              options: ShareOptions.initial(hasEarnedBadges: false),
            ),
          ),
        ),
      ),
    );
    final sprites = tester.widgetList<PixelSpriteView>(
      find.byType(PixelSpriteView),
    );
    expect(
      sprites.any((s) => identical(s.sprite, CharacterCatalog.squirrel.front)),
      isTrue,
    );
    expect(
      sprites.any((s) => identical(s.sprite, CharacterCatalog.hamster.front)),
      isFalse,
    );
  });
}
