import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../db/tables.dart';
import 'run_repository.dart';
import 'settings_repository.dart';

final userRecordsRepositoryProvider = Provider<UserRecordsRepository>((ref) {
  return UserRecordsRepository(ref.watch(appDatabaseProvider));
});

final userRecordsProvider = FutureProvider<UserRecords>((ref) async {
  final settings = await ref.watch(appSettingsProvider.future);
  return ref.watch(userRecordsRepositoryProvider).load(settings: settings);
});

class UserRecordsRepository {
  const UserRecordsRepository(this._database);

  final AppDatabase _database;

  Future<UserRecords> load({required AppSettings settings}) async {
    final runs =
        await (_database.select(_database.runs)
              ..where((run) => run.status.equals(RunStatusValues.completed))
              ..orderBy([(run) => OrderingTerm.asc(run.startedAt)]))
            .get();

    final firstRun = runs.isEmpty ? null : runs.first;
    final firstRunDate = firstRun == null
        ? null
        : _dateTime(firstRun.startedAt);
    final totalDistanceMeters = runs.fold<double>(
      0,
      (sum, run) => sum + run.distanceM,
    );

    return UserRecords(
      totalRunCount: runs.length,
      totalDistanceMeters: totalDistanceMeters,
      firstRunDate: firstRunDate,
      hasSecondRun: runs.length >= 2,
      reranWithinSevenDays: _reranWithinSevenDays(runs),
      replayPlayCount: settings.replayPlayCount,
    );
  }

  static bool _reranWithinSevenDays(List<Run> runs) {
    if (runs.length < 2) {
      return false;
    }

    final firstStartedAt = _dateTime(runs.first.startedAt);
    for (final run in runs.skip(1)) {
      final difference = _dateTime(run.startedAt).difference(firstStartedAt);
      if (!difference.isNegative && difference <= const Duration(days: 7)) {
        return true;
      }
    }
    return false;
  }

  static DateTime _dateTime(int millisecondsSinceEpoch) {
    return DateTime.fromMillisecondsSinceEpoch(
      millisecondsSinceEpoch,
      isUtc: true,
    ).toLocal();
  }
}

class UserRecords {
  const UserRecords({
    required this.totalRunCount,
    required this.totalDistanceMeters,
    required this.firstRunDate,
    required this.hasSecondRun,
    required this.reranWithinSevenDays,
    required this.replayPlayCount,
  });

  final int totalRunCount;
  final double totalDistanceMeters;
  final DateTime? firstRunDate;
  final bool hasSecondRun;
  final bool reranWithinSevenDays;
  final int replayPlayCount;

  Map<String, Object?> toJson() {
    return {
      'totalRunCount': totalRunCount,
      'totalDistanceMeters': totalDistanceMeters,
      'firstRunDate': firstRunDate?.toIso8601String(),
      'hasSecondRun': hasSecondRun,
      'reranWithinSevenDays': reranWithinSevenDays,
      'replayPlayCount': replayPlayCount,
    };
  }
}
