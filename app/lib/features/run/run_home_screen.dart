import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/distance_format.dart';
import '../../data/repository/run_repository.dart';
import '../badges/badge_list_screen.dart';
import '../collection/run_collection_screen.dart';
import '../character/character_view.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_screen.dart';
import 'location_service.dart';
import 'run_active_screen.dart';
import 'run_session_controller.dart';

class RunHomeScreen extends ConsumerStatefulWidget {
  const RunHomeScreen({super.key});

  @override
  ConsumerState<RunHomeScreen> createState() => _RunHomeScreenState();
}

class _RunHomeScreenState extends ConsumerState<RunHomeScreen> {
  bool _checkedRecovery = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkRecovery());
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final runsAsync = ref.watch(completedRunsProvider);
    final runs = runsAsync.valueOrNull ?? const <RunSummary>[];
    final totalDistance = runs.fold<double>(
      0,
      (sum, run) => sum + run.distanceMeters,
    );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const CharacterFront(size: 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SCURRIGO',
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '今日も、とっとこ。',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '設定',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.settings),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '累計冒険距離',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatDistance(totalDistance),
                        style: textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const RunCollectionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.collections_bookmark),
                      label: const Text('コレクション'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const BadgeListScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.workspace_premium),
                      label: const Text('バッジ'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _startRun,
                icon: const Icon(Icons.directions_run),
                label: const Text('RUN START'),
              ),
              const SizedBox(height: 18),
              if (runs.isNotEmpty)
                Text(
                  '前回 ${formatDistance(runs.first.distanceMeters)}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _startRun() async {
    final readiness = await ref
        .read(runSessionControllerProvider.notifier)
        .start();
    if (!mounted) {
      return;
    }

    if (readiness == LocationReadiness.ready) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const RunActiveScreen()));
      return;
    }

    await _showLocationDialog(readiness);
  }

  Future<void> _showLocationDialog(LocationReadiness readiness) async {
    final dialog = locationReadinessDialog(readiness);

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(dialog.title),
          content: Text(dialog.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('閉じる'),
            ),
            if (dialog.opensLocationSettings)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref
                      .read(runSessionControllerProvider.notifier)
                      .openLocationSettings();
                },
                child: const Text('位置情報設定'),
              ),
            if (dialog.opensAppSettings)
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref
                      .read(runSessionControllerProvider.notifier)
                      .openAppSettings();
                },
                child: const Text('アプリ設定'),
              ),
          ],
        );
      },
    );
  }

  Future<void> _checkRecovery() async {
    if (_checkedRecovery || !mounted) {
      return;
    }
    _checkedRecovery = true;
    final incompleteRuns = await ref
        .read(runRepositoryProvider)
        .getIncompleteRunSummaries();
    if (!mounted || incompleteRuns.isEmpty) {
      return;
    }

    final run = incompleteRuns.first;
    final shouldRestore = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('未完了のRUNがあります'),
          content: Text('${formatDistance(run.distanceMeters)} の記録を復元しますか？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('破棄'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('復元'),
            ),
          ],
        );
      },
    );

    if (!mounted || shouldRestore == null) {
      return;
    }

    if (shouldRestore) {
      final restored = await ref
          .read(runSessionControllerProvider.notifier)
          .restore(run.id);
      if (mounted && restored) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const RunActiveScreen()),
        );
      }
    } else {
      await ref.read(runRepositoryProvider).discardRun(run.id);
    }
  }
}
