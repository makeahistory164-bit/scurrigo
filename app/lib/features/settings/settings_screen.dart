import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/date_format.dart';
import '../../core/format/distance_format.dart';
import '../../data/export/run_data_exporter.dart';
import '../../data/platform/app_info_service.dart';
import '../../data/repository/app_data_reset_repository.dart';
import '../../data/repository/run_repository.dart';
import '../../data/repository/settings_repository.dart';
import '../../data/repository/user_records_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import '../character/character.dart';
import '../character/character_naming_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../run/location_service.dart';
import 'privacy_policy_screen.dart';

final settingsLocationReadinessProvider =
    FutureProvider.autoDispose<LocationReadiness>((ref) {
      return ref.watch(locationServiceProvider).checkReadiness();
    });

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  RunExportKind? _exportingKind;
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final appInfoAsync = ref.watch(appInfoProvider);
    final locationAsync = ref.watch(settingsLocationReadinessProvider);
    final userRecordsAsync = ref.watch(userRecordsProvider);
    final busy = _exportingKind != null || _deleting;

    return ScurrigoLargeTitlePage(
      title: '設定',
      slivers: [
        SliverSafeArea(
          top: false,
          sliver: SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              scurrigoGutter,
              12,
              scurrigoGutter,
              24,
            ),
            sliver: SliverList.list(
              children: [
                ScurrigoGroupedSection(
                  header: 'いっしょに走る子',
                  dividerInset: 58,
                  children: [
                    ScurrigoListRow(
                      icon: CupertinoIcons.pencil,
                      title: '名前',
                      value: ref.watch(characterNameProvider),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const CharacterRenameScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                ScurrigoGroupedSection(
                  header: '位置情報',
                  footer: 'RUN中だけ位置情報を使います。変更は設定アプリで行います。',
                  dividerInset: 58,
                  children: [
                    _LocationPermissionTile(readinessAsync: locationAsync),
                  ],
                ),
                const ScurrigoGroupedSection(
                  header: '表示',
                  footer: 'MVPでは距離の単位を変更できません。',
                  dividerInset: 58,
                  children: [
                    ScurrigoListRow(
                      icon: CupertinoIcons.arrow_left_right,
                      title: '距離の単位',
                      value: 'km',
                    ),
                  ],
                ),
                ScurrigoGroupedSection(
                  header: 'データ',
                  footer: '書き出したファイルは「ファイル」App の「このiPhone内」→「SCURRIGO」に保存されます。',
                  dividerInset: 58,
                  children: [
                    ScurrigoListRow(
                      icon: CupertinoIcons.hand_raised,
                      title: 'プライバシーポリシー',
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                    ),
                    ScurrigoListRow(
                      icon: CupertinoIcons.square_arrow_up,
                      title: 'RUNデータを書き出す（完全版）',
                      subtitle: 'RUN、測位点、バッジ、天気を含むJSON',
                      showChevron: false,
                      trailing: _exportingKind == RunExportKind.full
                          ? const ScurrigoActivity()
                          : null,
                      onTap: busy ? null : () => _export(RunExportKind.full),
                    ),
                    ScurrigoListRow(
                      icon: CupertinoIcons.doc_text,
                      title: 'RUNデータを書き出す（集計のみ）',
                      subtitle: '緯度経度を含まないテスター共有用JSON',
                      showChevron: false,
                      trailing: _exportingKind == RunExportKind.summary
                          ? const ScurrigoActivity()
                          : null,
                      onTap: busy ? null : () => _export(RunExportKind.summary),
                    ),
                  ],
                ),
                _UserRecordsPanel(recordsAsync: userRecordsAsync),
                ScurrigoGroupedSection(
                  footer: 'RUN、測位点、獲得バッジ、サムネイル、設定をこの端末から削除します。元に戻せません。',
                  children: [
                    ScurrigoListRow(
                      title: 'すべてのデータを削除',
                      destructive: true,
                      trailing: _deleting ? const ScurrigoActivity() : null,
                      onTap: busy ? null : _confirmDeleteAllData,
                    ),
                  ],
                ),
                _AppInfoPanel(
                  appInfoAsync: appInfoAsync,
                  onOpenLicenses: () {
                    final info = appInfoAsync.valueOrNull;
                    showLicensePage(
                      context: context,
                      applicationName: info?.appName ?? 'SCURRIGO',
                      applicationVersion: info?.versionLabel,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _export(RunExportKind kind) async {
    setState(() {
      _exportingKind = kind;
    });

    try {
      final exported = await ref.read(runDataExporterProvider).export(kind);
      if (!mounted) {
        return;
      }
      await _showExportedDialog(exported);
    } on Object {
      if (mounted) {
        await showScurrigoAlert<void>(
          context: context,
          title: '書き出しに失敗しました',
          message: '時間をおいてもう一度試してください。',
          actions: const [
            ScurrigoAlertAction(label: '閉じる', value: null, isDefault: true),
          ],
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _exportingKind = null;
        });
      }
    }
  }

  Future<void> _showExportedDialog(RunExportFile exported) {
    return showScurrigoAlert<void>(
      context: context,
      title: '書き出しました',
      message:
          '${exported.fileName}\n\n'
          '「ファイル」App →「このiPhone内」→「SCURRIGO」から取り出せます。',
      actions: const [
        ScurrigoAlertAction(label: 'OK', value: null, isDefault: true),
      ],
    );
  }

  Future<void> _confirmDeleteAllData() async {
    final confirmed = await showScurrigoAlert<bool>(
      context: context,
      title: 'すべてのデータを削除しますか？',
      message:
          'RUN、測位点、獲得バッジ、サムネイル、設定をこの端末から削除します。'
          'この操作は元に戻せません。',
      barrierDismissible: true,
      actions: const [
        ScurrigoAlertAction(label: 'キャンセル', value: false, isDefault: true),
        ScurrigoAlertAction(label: '削除', value: true, isDestructive: true),
      ],
    );
    if (confirmed != true) {
      return;
    }

    setState(() {
      _deleting = true;
    });

    try {
      await ref.read(appDataResetRepositoryProvider).deleteAllData();
      ref
        ..invalidate(completedRunsProvider)
        ..invalidate(earnedBadgesByRunProvider)
        ..invalidate(badgeStatesProvider)
        ..invalidate(runDetailsProvider)
        ..invalidate(appSettingsProvider)
        ..invalidate(userRecordsProvider);
      if (!mounted) {
        return;
      }
      await showScurrigoAlert<void>(
        context: context,
        title: '削除しました',
        message: '初回状態に戻しました。',
        actions: const [
          ScurrigoAlertAction(label: 'OK', value: null, isDefault: true),
        ],
      );
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on Object {
      if (mounted) {
        await showScurrigoAlert<void>(
          context: context,
          title: '削除に失敗しました',
          message: '時間をおいてもう一度試してください。',
          actions: const [
            ScurrigoAlertAction(label: '閉じる', value: null, isDefault: true),
          ],
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _deleting = false;
        });
      }
    }
  }
}

class _LocationPermissionTile extends ConsumerWidget {
  const _LocationPermissionTile({required this.readinessAsync});

  final AsyncValue<LocationReadiness> readinessAsync;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readiness = readinessAsync.valueOrNull;
    final dialog = readiness == null
        ? null
        : locationReadinessDialog(readiness);
    final c = ScurrigoColors.of(context);
    return ScurrigoListRow(
      icon: CupertinoIcons.location_fill,
      title: '許可の状態',
      subtitle: readinessAsync.when(
        data: _readinessLabel,
        loading: () => '確認中',
        error: (_, _) => '確認できませんでした',
      ),
      trailing: ScurrigoBarButton(
        icon: CupertinoIcons.arrow_clockwise,
        label: '許可の状態を更新',
        color: c.muted,
        onPressed: () => ref.invalidate(settingsLocationReadinessProvider),
      ),
      onTap: () {
        if (dialog?.opensLocationSettings == true) {
          ref.read(locationServiceProvider).openLocationSettings();
        } else {
          ref.read(locationServiceProvider).openAppSettings();
        }
      },
    );
  }

  static String _readinessLabel(LocationReadiness readiness) {
    return switch (readiness) {
      LocationReadiness.ready => '許可されています',
      LocationReadiness.serviceDisabled => '端末の位置情報サービスがオフです',
      LocationReadiness.denied => '許可されていません',
      LocationReadiness.deniedForever => '設定アプリでの許可が必要です',
      LocationReadiness.unavailable => 'この端末では利用できません',
    };
  }
}

class _UserRecordsPanel extends StatelessWidget {
  const _UserRecordsPanel({required this.recordsAsync});

  final AsyncValue<UserRecords> recordsAsync;

  @override
  Widget build(BuildContext context) {
    return ScurrigoGroupedSection(
      header: '自分の記録',
      children: recordsAsync.when(
        data: (records) => [
          ScurrigoListRow(
            title: '総RUN数',
            value: '${records.totalRunCount} RUN',
          ),
          ScurrigoListRow(
            title: '累計距離',
            value: formatDistance(records.totalDistanceMeters),
          ),
          ScurrigoListRow(
            title: '初回RUNの日付',
            value: records.firstRunDate == null
                ? 'まだありません'
                : formatRunDate(records.firstRunDate!),
          ),
          ScurrigoListRow(
            title: '2回目のRUN',
            value: _yesNo(records.hasSecondRun),
          ),
          ScurrigoListRow(
            title: '初回から7日以内の再RUN',
            value: _yesNo(records.reranWithinSevenDays),
          ),
          ScurrigoListRow(
            title: 'RUN REPLAY 再生回数',
            value: '${records.replayPlayCount} 回',
          ),
        ],
        loading: () => const [
          ScurrigoListRow(title: '読み込み中', trailing: ScurrigoActivity()),
        ],
        error: (_, _) => const [
          ScurrigoListRow(title: '自分の記録', value: '読み込めませんでした'),
        ],
      ),
    );
  }

  static String _yesNo(bool value) => value ? 'はい' : 'いいえ';
}

class _AppInfoPanel extends StatelessWidget {
  const _AppInfoPanel({
    required this.appInfoAsync,
    required this.onOpenLicenses,
  });

  final AsyncValue<AppInfo> appInfoAsync;
  final VoidCallback onOpenLicenses;

  @override
  Widget build(BuildContext context) {
    final licenses = ScurrigoListRow(
      title: 'オープンソースライセンス',
      onTap: onOpenLicenses,
    );
    return ScurrigoGroupedSection(
      header: 'アプリ情報',
      children: appInfoAsync.when(
        data: (info) => [
          ScurrigoListRow(title: 'アプリ名', value: info.appName),
          ScurrigoListRow(title: 'バージョン', value: info.version),
          ScurrigoListRow(title: 'ビルド番号', value: info.buildNumber),
          licenses,
        ],
        loading: () => [
          const ScurrigoListRow(title: 'アプリ情報', value: '確認中'),
          licenses,
        ],
        error: (_, _) => [
          const ScurrigoListRow(title: 'アプリ情報', value: '確認できませんでした'),
          licenses,
        ],
      ),
    );
  }
}
