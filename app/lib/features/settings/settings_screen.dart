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

    return Scaffold(
      appBar: AppBar(title: const Text('設定')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: [
            _SectionTitle('位置情報'),
            _LocationPermissionTile(readinessAsync: locationAsync),
            _SectionTitle('表示'),
            const _StaticTile(
              icon: Icons.straighten,
              title: '距離の単位',
              subtitle: 'km 固定（MVPでは変更できません）',
              trailing: _FixedBadge(),
            ),
            _SectionTitle('データ'),
            _ActionTile(
              icon: Icons.privacy_tip,
              title: 'プライバシーポリシー',
              subtitle: 'アプリ内で本文を確認します',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                );
              },
            ),
            _ActionTile(
              icon: Icons.file_download,
              title: 'RUNデータを書き出す（完全版）',
              subtitle: 'RUN、測位点、バッジ、天気を含むJSON',
              enabled: _exportingKind == null && !_deleting,
              trailing: _exportingKind == RunExportKind.full
                  ? const _TileProgress()
                  : null,
              onTap: () => _export(RunExportKind.full),
            ),
            _ActionTile(
              icon: Icons.summarize,
              title: 'RUNデータを書き出す（集計のみ）',
              subtitle: '緯度経度を含まないテスター共有用JSON',
              enabled: _exportingKind == null && !_deleting,
              trailing: _exportingKind == RunExportKind.summary
                  ? const _TileProgress()
                  : null,
              onTap: () => _export(RunExportKind.summary),
            ),
            _SectionTitle('自分の記録'),
            _UserRecordsPanel(recordsAsync: userRecordsAsync),
            _SectionTitle('リセット'),
            _ActionTile(
              icon: Icons.delete_forever,
              title: 'すべてのデータを削除',
              subtitle: 'RUN、測位点、獲得バッジ、サムネイル、設定を削除します',
              enabled: !_deleting && _exportingKind == null,
              trailing: _deleting ? const _TileProgress() : null,
              destructive: true,
              onTap: _confirmDeleteAllData,
            ),
            _SectionTitle('アプリ情報'),
            _AppInfoPanel(appInfoAsync: appInfoAsync),
            _ActionTile(
              icon: Icons.article,
              title: 'オープンソースライセンス',
              subtitle: 'Flutter標準のライセンス表記を表示します',
              onTap: () {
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
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('書き出しに失敗しました'),
            content: const Text('時間をおいてもう一度試してください。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('閉じる'),
              ),
            ],
          ),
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
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('書き出しました'),
          content: Text(
            '作成したファイル: ${exported.fileName}\n\n'
            '取り出し方:\n'
            'ファイル App → このiPhone内 → SCURRIGO → ${exported.fileName}',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmDeleteAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('すべてのデータを削除しますか？'),
          content: const Text(
            'RUN、測位点、獲得バッジ、サムネイル、設定をこの端末から削除します。'
            'この操作は元に戻せません。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('キャンセル'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('削除'),
            ),
          ],
        );
      },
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
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('削除しました'),
            content: const Text('初回状態に戻しました。'),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on Object {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('削除に失敗しました'),
            content: const Text('時間をおいてもう一度試してください。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('閉じる'),
              ),
            ],
          ),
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
    return _ActionTile(
      icon: Icons.location_on,
      title: '位置情報の許可状態',
      subtitle: readinessAsync.when(
        data: _readinessLabel,
        loading: () => '確認中',
        error: (_, _) => '確認できませんでした',
      ),
      trailing: IconButton(
        tooltip: '更新',
        onPressed: () => ref.invalidate(settingsLocationReadinessProvider),
        icon: const Icon(Icons.refresh),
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
    return recordsAsync.when(
      data: (records) => _Panel(
        children: [
          _InfoRow(label: '総RUN数', value: '${records.totalRunCount} RUN'),
          _InfoRow(
            label: '累計距離',
            value: formatDistance(records.totalDistanceMeters),
          ),
          _InfoRow(
            label: '初回RUNの日付',
            value: records.firstRunDate == null
                ? 'まだありません'
                : formatRunDate(records.firstRunDate!),
          ),
          _InfoRow(label: '2回目のRUN', value: _yesNo(records.hasSecondRun)),
          _InfoRow(
            label: '初回から7日以内の再RUN',
            value: _yesNo(records.reranWithinSevenDays),
          ),
          _InfoRow(
            label: 'RUN REPLAY 再生回数',
            value: '${records.replayPlayCount} 回',
          ),
        ],
      ),
      loading: () => const _Panel(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(),
          ),
        ],
      ),
      error: (_, _) => const _Panel(
        children: [_InfoRow(label: '自分の記録', value: '読み込めませんでした')],
      ),
    );
  }

  static String _yesNo(bool value) => value ? 'はい' : 'いいえ';
}

class _AppInfoPanel extends StatelessWidget {
  const _AppInfoPanel({required this.appInfoAsync});

  final AsyncValue<AppInfo> appInfoAsync;

  @override
  Widget build(BuildContext context) {
    return appInfoAsync.when(
      data: (info) => _Panel(
        children: [
          _InfoRow(label: 'アプリ名', value: info.appName),
          _InfoRow(label: 'バージョン', value: info.version),
          _InfoRow(label: 'ビルド番号', value: info.buildNumber),
        ],
      ),
      loading: () => const _Panel(
        children: [_InfoRow(label: 'アプリ情報', value: '確認中')],
      ),
      error: (_, _) => const _Panel(
        children: [_InfoRow(label: 'アプリ情報', value: '確認できませんでした')],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _StaticTile extends StatelessWidget {
  const _StaticTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return _TileSurface(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: trailing,
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
    this.enabled = true,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final bool enabled;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = destructive ? colorScheme.error : null;
    return _TileSurface(
      child: ListTile(
        enabled: enabled,
        leading: Icon(icon, color: enabled ? color : null),
        title: Text(
          title,
          style: color == null ? null : TextStyle(color: color),
        ),
        subtitle: Text(subtitle),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return _TileSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TileSurface extends StatelessWidget {
  const _TileSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _FixedBadge extends StatelessWidget {
  const _FixedBadge();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Text(
          '固定',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colorScheme.onPrimaryContainer,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _TileProgress extends StatelessWidget {
  const _TileProgress();

  @override
  Widget build(BuildContext context) {
    return const SizedBox.square(
      dimension: 22,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
