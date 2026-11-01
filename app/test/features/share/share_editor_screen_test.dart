import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/badges/badge_definition.dart';
import 'package:scurrigo/data/platform/share_service.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/share/share_editor_screen.dart';
import 'package:scurrigo/ui/scurrigo_widgets.dart';
import 'package:scurrigo/ui/theme.dart';

import '../../helpers/geo_test_helpers.dart';

void main() {
  testWidgets('項目切り替え、Privacy初期値、共有画像の受け渡し', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = _FakeShareService();
    final details = _details();
    final badge = EarnedBadge(
      definition: BadgeDefinition.first5k,
      earnedAt: DateTime(2026, 10, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          characterNameForProvider('hamster').overrideWithValue('ころ'),
          earnedBadgesByRunProvider.overrideWith(
            (ref) => Stream.value({
              details.summary.id: [badge],
            }),
          ),
          shareServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp(
          theme: buildScurrigoTheme(Brightness.light),
          home: ShareEditorScreen(details: details),
        ),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isTrue,
    );
    expect(
      tester
          .widget<ScurrigoChip>(find.widgetWithText(ScurrigoChip, '距離'))
          .selected,
      isTrue,
    );

    await tester.tap(find.widgetWithText(ScurrigoChip, '距離'));
    await tester.pump();
    expect(
      tester
          .widget<ScurrigoChip>(find.widgetWithText(ScurrigoChip, '距離'))
          .selected,
      isFalse,
    );

    await tester.ensureVisible(find.text('共有する'));
    await tester.pump(const Duration(milliseconds: 300));
    // 画像の書き出しとファイル書き込みは実時間で進むので、runAsync の中で待つ。
    // 共有中はインジケーターが回り続けるため pumpAndSettle は使えない。
    await tester.tap(find.text('共有する'));
    // 書き出しは次のフレームを待つので、フレームを進めながら待つ。
    for (var i = 0; i < 100 && service.imageHeight == null; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
    }
    await tester.pump();

    expect(service.shareCount, 1);
    expect(service.receivedExistingFile, isTrue);
    expect(service.imageWidth, 1080);
    expect(service.imageHeight, 1920);
  });
}

RunDetails _details() {
  final points = [
    testPoint(eastMeters: 0),
    testPoint(eastMeters: 500, northMeters: 300),
    testPoint(eastMeters: 1200, northMeters: 100),
  ];
  return RunDetails(
    summary: RunSummary(
      id: 'share-test',
      startedAt: DateTime(2026, 10, 1, 8, 30),
      finishedAt: DateTime(2026, 10, 1, 9, 1),
      duration: const Duration(minutes: 31, seconds: 42),
      distanceMeters: 5240,
      avgPaceSecondsPerKm: 363,
      weather: null,
      thumbnailPath: null,
      status: 'completed',
    ),
    routePoints: const [],
    simplifiedPoints: points,
    simplifiedSegments: [points],
  );
}

class _FakeShareService implements ShareService {
  var shareCount = 0;
  var receivedExistingFile = false;
  int? imageWidth;
  int? imageHeight;

  @override
  Future<String?> pickPhoto() async => null;

  @override
  Future<bool> shareImage(String path) async {
    shareCount++;
    final file = File(path);
    receivedExistingFile = await file.exists();
    final bytes = await file.readAsBytes();
    imageWidth = _readUint32(bytes, 16);
    imageHeight = _readUint32(bytes, 20);
    return true;
  }

  int _readUint32(List<int> bytes, int offset) {
    return bytes[offset] << 24 |
        bytes[offset + 1] << 16 |
        bytes[offset + 2] << 8 |
        bytes[offset + 3];
  }
}
