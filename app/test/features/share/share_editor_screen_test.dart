import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/core/badges/badge_definition.dart';
import 'package:scurrigo/data/platform/share_service.dart';
import 'package:scurrigo/data/repository/run_repository.dart';
import 'package:scurrigo/features/character/character.dart';
import 'package:scurrigo/features/share/share_editor_screen.dart';
import 'package:scurrigo/features/share/share_card.dart';
import 'package:scurrigo/features/share/share_options.dart';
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

  testWidgets('写真を読み込めないときは理由のコードと再試行の案内を出す', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          characterNameForProvider('hamster').overrideWithValue('ころ'),
          earnedBadgesByRunProvider.overrideWith(
            (ref) => Stream.value(const {}),
          ),
          shareServiceProvider.overrideWithValue(
            _FakeShareService(
              pickError: PlatformException(
                code: 'photo_load_failed',
                message: 'NSCocoaErrorDomain 4097',
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: buildScurrigoTheme(Brightness.light),
          home: ShareEditorScreen(details: _details()),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('写真'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('撮った写真から選ぶ'));
    await tester.pumpAndSettle();

    expect(find.text('写真を読み込めませんでした'), findsOneWidget);
    expect(find.textContaining('photo_load_failed'), findsOneWidget);
    expect(find.textContaining('別の写真'), findsOneWidget);
  });
  for (final camera in [true, false]) {
    testWidgets('${camera ? "撮影" : "PHPicker"}で写真を背景にして選び直せる', (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'share-photo-test-',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final photo = File('${directory.path}/photo.png');
      photo.writeAsBytesSync(kTransparentImage);
      final service = _FakeShareService(photoPath: photo.path);
      await _pumpEditor(tester, service);
      await tester.tap(find.text('写真'));
      await tester.pumpAndSettle();
      expect(find.text('写真を撮る'), findsOneWidget);
      expect(find.text('撮った写真から選ぶ'), findsOneWidget);
      await tester.tap(find.text(camera ? '写真を撮る' : '撮った写真から選ぶ'));
      await tester.pumpAndSettle();
      expect(service.takeCount, camera ? 1 : 0);
      expect(service.pickCount, camera ? 0 : 1);
      var card = tester.widget<ShareCard>(find.byType(ShareCard));
      expect(card.photoPath, photo.path);
      expect(card.options.background, ShareBackground.photo);
      expect(card.options.layout, ShareLayout.route);
      await tester.tap(find.text('写真を選び直す'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('閉じる'));
      await tester.pumpAndSettle();
      card = tester.widget<ShareCard>(find.byType(ShareCard));
      expect(card.photoPath, photo.path);
      expect(card.options.background, ShareBackground.photo);
      // 標準に戻ってから写真を選ぶ場合も必ず選択肢を表示する。
      await tester.tap(find.text('標準（草原）'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('写真'));
      await tester.pumpAndSettle();
      expect(find.text('写真を撮る'), findsOneWidget);
      await tester.tap(find.text('閉じる'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ShareCard>(find.byType(ShareCard)).options.background,
        ShareBackground.standard,
      );
    });
  }

  testWidgets('選択肢とネイティブ写真選択のキャンセルは背景を変えない', (tester) async {
    final service = _FakeShareService();
    await _pumpEditor(tester, service);
    final initial = tester.widget<ShareCard>(find.byType(ShareCard)).options;
    for (final choice in ['閉じる', '写真を撮る', '撮った写真から選ぶ']) {
      await tester.tap(find.text('写真'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      final card = tester.widget<ShareCard>(find.byType(ShareCard));
      expect(card.photoPath, isNull);
      expect(card.options.background, initial.background);
      expect(card.options.layout, initial.layout);
    }
    expect(service.takeCount, 1);
    expect(service.pickCount, 1);
  });

  testWidgets('camera_denied は設定への案内を表示して設定を開く', (tester) async {
    final service = _FakeShareService(
      takeError: PlatformException(code: 'camera_denied'),
    );
    await _pumpEditor(tester, service);
    await tester.tap(find.text('写真'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('写真を撮る'));
    await tester.pumpAndSettle();
    expect(find.text('カメラを使えません'), findsOneWidget);
    expect(find.textContaining('「設定」アプリ'), findsOneWidget);
    expect(find.text('閉じる'), findsOneWidget);
    await tester.tap(find.text('設定を開く'));
    await tester.pumpAndSettle();
    expect(service.settingsCount, 1);
    expect(
      tester.widget<ShareCard>(find.byType(ShareCard)).options.background,
      ShareBackground.standard,
    );
  });

  testWidgets('camera_unavailable は端末の案内を表示する', (tester) async {
    await _pumpEditor(
      tester,
      _FakeShareService(
        takeError: PlatformException(code: 'camera_unavailable'),
      ),
    );
    await tester.tap(find.text('写真'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('写真を撮る'));
    await tester.pumpAndSettle();
    expect(find.text('この端末ではカメラを使えません'), findsOneWidget);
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
  _FakeShareService({this.pickError, this.takeError, this.photoPath});

  final PlatformException? takeError;
  final String? photoPath;
  var takeCount = 0;
  var pickCount = 0;
  var settingsCount = 0;

  final PlatformException? pickError;
  var shareCount = 0;
  var receivedExistingFile = false;
  int? imageWidth;
  int? imageHeight;

  @override
  Future<String?> pickPhoto() async {
    pickCount++;
    if (pickError != null) throw pickError!;
    return photoPath;
  }

  @override
  Future<String?> takePhoto() async {
    takeCount++;
    if (takeError != null) throw takeError!;
    return photoPath;
  }

  @override
  Future<void> openSettings() async {
    settingsCount++;
  }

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

Future<void> _pumpEditor(WidgetTester tester, ShareService service) async {
  tester.view.physicalSize = const Size(390, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        characterNameForProvider('hamster').overrideWithValue('ころ'),
        earnedBadgesByRunProvider.overrideWith((ref) => Stream.value(const {})),
        shareServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(
        theme: buildScurrigoTheme(Brightness.light),
        home: ShareEditorScreen(details: _details()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

const kTransparentImage = <int>[
  0x89,
  0x50,
  0x4e,
  0x47,
  0x0d,
  0x0a,
  0x1a,
  0x0a,
  0x00,
  0x00,
  0x00,
  0x0d,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1f,
  0x15,
  0xc4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0b,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9c,
  0x63,
  0x60,
  0x00,
  0x02,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x7a,
  0x5e,
  0xab,
  0x3f,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4e,
  0x44,
  0xae,
  0x42,
  0x60,
  0x82,
];
