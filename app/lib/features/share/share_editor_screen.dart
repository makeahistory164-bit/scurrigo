import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/share/privacy_trim.dart';
import '../../core/geo/geo_point.dart';
import '../../data/platform/share_service.dart';
import '../../data/repository/run_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character.dart';
import 'share_card.dart';
import 'share_options.dart';

class ShareEditorScreen extends ConsumerStatefulWidget {
  const ShareEditorScreen({super.key, required this.details});

  final RunDetails details;

  @override
  ConsumerState<ShareEditorScreen> createState() => _ShareEditorScreenState();
}

class _ShareEditorScreenState extends ConsumerState<ShareEditorScreen> {
  final _boundaryKey = GlobalKey();
  late ShareOptions _options;
  String? _photoPath;
  bool _sharing = false;
  bool _badgeChoiceTouched = false;

  @override
  void initState() {
    super.initState();
    final badges =
        ref
            .read(earnedBadgesByRunProvider)
            .valueOrNull?[widget.details.summary.id] ??
        const <EarnedBadge>[];
    _options = ShareOptions.initial(hasEarnedBadges: badges.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final badgesAsync = ref.watch(earnedBadgesByRunProvider);
    final badges =
        badgesAsync.valueOrNull?[widget.details.summary.id] ??
        const <EarnedBadge>[];
    ref.listen(earnedBadgesByRunProvider, (previous, next) {
      final nextBadges =
          next.valueOrNull?[widget.details.summary.id] ?? const <EarnedBadge>[];
      if (!_badgeChoiceTouched &&
          nextBadges.isNotEmpty &&
          !_options.showBadge) {
        setState(() => _options = _options.copyWith(showBadge: true));
      }
    });

    final c = ScurrigoColors.of(context);
    final sourceSegments = <List<GeoPoint>>[
      for (final segment in widget.details.simplifiedSegments)
        if (segment.isNotEmpty) segment,
    ];
    final fallbackSegments = sourceSegments.isEmpty
        ? [widget.details.validPoints]
        : widget.details.simplifiedSegments;
    final visibleSegments = _options.privacyShare
        ? trimRouteForPrivacy(fallbackSegments)
        : fallbackSegments;

    return ProviderScope(
      overrides: [
        selectedCharacterProvider.overrideWithValue(
          CharacterCatalog.byId(widget.details.summary.characterId),
        ),
      ],
      child: Scaffold(
        backgroundColor: c.sky,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          // 「キャンセル」が1行に収まる幅（左右の余白込み）。
          leadingWidth: 124,
          // 端末の文字サイズが大きくても折り返さず、縮めて収める。
          leading: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: ScurrigoTextButton(
              label: 'キャンセル',
              onPressed: _sharing ? null : () => Navigator.of(context).pop(),
            ),
          ),
          title: const Text('SHARE YOUR RUN'),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                scurrigoGutter,
                10,
                scurrigoGutter,
                28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: SizedBox(
                      width: 162,
                      height: 288,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: c.shadow,
                              offset: const Offset(0, 6),
                              blurRadius: 22,
                              spreadRadius: -10,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: RepaintBoundary(
                              key: _boundaryKey,
                              child: ShareCard(
                                details: widget.details,
                                segments: visibleSegments,
                                characterName: ref.watch(
                                  characterNameForProvider(
                                    widget.details.summary.characterId,
                                  ),
                                ),
                                badges: badges,
                                options: _options,
                                photoPath: _photoPath,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const ScurrigoSectionLabel('背景'),
                  CupertinoSlidingSegmentedControl<ShareBackground>(
                    groupValue: _options.background,
                    thumbColor: c.panel,
                    backgroundColor: c.rule,
                    children: const {
                      ShareBackground.photo: Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text('写真'),
                      ),
                      ShareBackground.standard: Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Text('標準（草原）'),
                      ),
                    },
                    onValueChanged: (value) {
                      if (!_sharing) {
                        unawaited(_selectBackground(value));
                      }
                    },
                  ),
                  if (_options.background == ShareBackground.photo) ...[
                    const SizedBox(height: 8),
                    ScurrigoPressable(
                      onTap: _sharing ? null : _choosePhoto,
                      semanticLabel: '写真を選び直す',
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(CupertinoIcons.photo),
                          SizedBox(width: 8),
                          Text('写真を選び直す'),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const ScurrigoSectionLabel('レイアウト'),
                  Row(
                    children: [
                      Expanded(
                        child: _LayoutChoice(
                          title: '軌跡が主役',
                          subtitle: '景色を広く',
                          selected: _options.layout == ShareLayout.route,
                          onTap: _sharing
                              ? null
                              : () => _update(
                                  _options.copyWith(layout: ShareLayout.route),
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _LayoutChoice(
                          title: '数値が主役',
                          subtitle: '距離を大きく',
                          selected: _options.layout == ShareLayout.metrics,
                          onTap: _sharing
                              ? null
                              : () => _update(
                                  _options.copyWith(
                                    layout: ShareLayout.metrics,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const ScurrigoSectionLabel('表示する項目'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _optionChip(
                        label: '距離',
                        selected: _options.showDistance,
                        toggle: () => _update(
                          _options.copyWith(
                            showDistance: !_options.showDistance,
                          ),
                        ),
                      ),
                      _optionChip(
                        label: '時間',
                        selected: _options.showDuration,
                        toggle: () => _update(
                          _options.copyWith(
                            showDuration: !_options.showDuration,
                          ),
                        ),
                      ),
                      _optionChip(
                        label: 'ペース',
                        selected: _options.showPace,
                        toggle: () => _update(
                          _options.copyWith(showPace: !_options.showPace),
                        ),
                      ),
                      _optionChip(
                        label: '日付',
                        selected: _options.showDate,
                        toggle: () => _update(
                          _options.copyWith(showDate: !_options.showDate),
                        ),
                      ),
                      _optionChip(
                        label:
                            '名前（${ref.watch(characterNameForProvider(widget.details.summary.characterId))}）',
                        selected: _options.showName,
                        toggle: () => _update(
                          _options.copyWith(showName: !_options.showName),
                        ),
                      ),
                      _optionChip(
                        label: 'バッジ',
                        selected: _options.showBadge,
                        enabled: badges.isNotEmpty,
                        toggle: () {
                          _badgeChoiceTouched = true;
                          _update(
                            _options.copyWith(showBadge: !_options.showBadge),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ScurrigoCard(
                    padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                    radius: 18,
                    shadow: false,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.leafLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              CupertinoIcons.lock_fill,
                              size: 18,
                              color: c.leaf,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Privacy Share',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'スタートとゴールの前後200mを描かず、時刻を出しません。',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          label: 'Privacy Share',
                          child: CupertinoSwitch(
                            value: _options.privacyShare,
                            activeTrackColor: c.leaf,
                            onChanged: _sharing
                                ? null
                                : (value) => _update(
                                    _options.copyWith(privacyShare: value),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ScurrigoPrimaryButton(
                    label: '共有する',
                    icon: CupertinoIcons.share,
                    tone: ScurrigoButtonTone.leaf,
                    loading: _sharing,
                    onPressed: _sharing ? null : _share,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'iOSの共有シートが開きます（Instagram・TikTok・「画像を保存」など）',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  ScurrigoChip _optionChip({
    required String label,
    required bool selected,
    required VoidCallback toggle,
    bool enabled = true,
  }) {
    return ScurrigoChip(
      label: label,
      selected: selected,
      onTap: _sharing || !enabled ? null : toggle,
    );
  }

  Future<void> _selectBackground(ShareBackground? background) async {
    if (_sharing || background == null) return;
    if (background == ShareBackground.photo) {
      await _choosePhoto();
      return;
    }
    _update(
      _options.copyWith(
        background: ShareBackground.standard,
        layout: ShareLayout.metrics,
      ),
    );
  }

  Future<void> _choosePhoto() async {
    if (_sharing) return;
    final camera = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        actions: [
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('写真を撮る'),
          ),
          CupertinoActionSheetAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('撮った写真から選ぶ'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('閉じる'),
        ),
      ),
    );
    if (!mounted || _sharing || camera == null) return;
    await _pickPhoto(camera: camera);
  }

  Future<void> _pickPhoto({required bool camera}) async {
    try {
      final service = ref.read(shareServiceProvider);
      final path = await (camera ? service.takePhoto() : service.pickPhoto());
      if (!mounted || path == null) {
        return;
      }
      setState(() {
        _photoPath = path;
        _options = _options.copyWith(
          background: ShareBackground.photo,
          layout: ShareLayout.route,
        );
      });
    } on PlatformException catch (error) {
      if (mounted) {
        if (error.code == 'camera_denied') {
          final open = await showScurrigoAlert<bool>(
            context: context,
            title: 'カメラを使えません',
            message: '「設定」アプリで SCURRIGO のカメラへのアクセスを許可してください。',
            actions: const [
              ScurrigoAlertAction(label: '閉じる', value: false),
              ScurrigoAlertAction(label: '設定を開く', value: true),
            ],
          );
          if (open == true && mounted) {
            try {
              await ref.read(shareServiceProvider).openSettings();
            } on PlatformException catch (error) {
              if (mounted) await _showPhotoError(error.code);
            }
          }
        } else if (error.code == 'camera_unavailable') {
          await showScurrigoAlert<void>(
            context: context,
            title: 'この端末ではカメラを使えません',
            actions: const [ScurrigoAlertAction(label: '閉じる', value: null)],
          );
        } else {
          await _showPhotoError('${error.code} ${error.message ?? ''}'.trim());
        }
      }
    } on Object {
      if (mounted) {
        await _showPhotoError(null);
      }
    }
  }

  Future<void> _share() async {
    if (_sharing) {
      return;
    }
    setState(() => _sharing = true);
    Directory? exportDirectory;
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('共有画像を描画できません');
      }
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (bytes == null) {
        throw StateError('共有画像を作成できません');
      }

      exportDirectory = await Directory.systemTemp.createTemp(
        'scurrigo-share-',
      );
      final file = File('${exportDirectory.path}/scurrigo-run.png');
      await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await ref.read(shareServiceProvider).shareImage(file.path);
    } on Object {
      if (mounted) {
        await _showError('共有画像を作成できませんでした');
      }
    } finally {
      if (exportDirectory != null) {
        try {
          await exportDirectory.delete(recursive: true);
        } on Object {
          // 一時ファイルなので、OSによる後続のクリーンアップに任せる。
        }
      }
      if (mounted) {
        setState(() => _sharing = false);
      }
    }
  }

  void _update(ShareOptions value) {
    setState(() => _options = value);
  }

  Future<void> _showPhotoError(String? detail) {
    return showScurrigoAlert<void>(
      context: context,
      title: '写真を読み込めませんでした',
      message:
          '通信できる場所でもう一度試すか、別の写真を選んでください。'
          '${detail == null ? '' : '\n（$detail）'}',
      actions: const [ScurrigoAlertAction(label: 'OK', value: null)],
    );
  }

  Future<void> _showError(String message) {
    return showScurrigoAlert<void>(
      context: context,
      title: '共有できませんでした',
      message: message,
      actions: const [ScurrigoAlertAction(label: 'OK', value: null)],
    );
  }
}

class _LayoutChoice extends StatelessWidget {
  const _LayoutChoice({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    return ScurrigoPressable(
      onTap: onTap,
      color: selected ? c.leafLight : c.panel,
      foregroundColor: selected ? c.leaf : c.ink,
      shadow: !selected,
      border: Border.all(
        color: selected ? c.leaf : Colors.transparent,
        width: 1.5,
      ),
      radius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              color: selected ? c.leaf : c.muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
