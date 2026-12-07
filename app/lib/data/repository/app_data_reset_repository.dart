import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../db/database.dart';
import '../storage/run_thumbnail_generator.dart';
import 'run_repository.dart';

final appDataResetRepositoryProvider = Provider<AppDataResetRepository>((ref) {
  return AppDataResetRepository(
    database: ref.watch(appDatabaseProvider),
    thumbnailGenerator: ref.watch(runThumbnailGeneratorProvider),
  );
});

class AppDataResetRepository {
  const AppDataResetRepository({
    required this.database,
    required this.thumbnailGenerator,
  });

  final AppDatabase database;
  final RunThumbnailGenerator thumbnailGenerator;

  Future<void> deleteAllData() async {
    await database.transaction(() async {
      await database.delete(database.runBadges).go();
      await database.delete(database.routePoints).go();
      await database.delete(database.runPolylineSimplified).go();
      await database.delete(database.runs).go();
      await database.delete(database.characterNames).go();
      await database.delete(database.settings).go();
    });
    await _deleteThumbnailDirectory();
  }

  Future<void> _deleteThumbnailDirectory() async {
    final directory = await thumbnailGenerator.directory();
    if (directory == null || !await directory.exists()) {
      return;
    }

    await for (final entity in directory.list()) {
      if (entity is File) {
        await entity.delete();
      } else if (entity is Directory) {
        await entity.delete(recursive: true);
      }
    }
  }
}
