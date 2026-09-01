import '../weather/run_weather.dart';
import 'badge_definition.dart';

typedef LocalTimeConverter = DateTime Function(DateTime utc);

class BadgeRunFacts {
  const BadgeRunFacts({
    required this.runId,
    required this.startedAtUtc,
    required this.distanceMeters,
    required this.weather,
  });

  final String runId;
  final DateTime startedAtUtc;
  final double distanceMeters;
  final RunWeather? weather;
}

class BadgeEvaluationContext {
  const BadgeEvaluationContext({
    required this.currentRun,
    required this.priorCompletedRuns,
    required this.globallyEarnedBadgeIds,
    required this.currentRunBadgeIds,
    this.toLocalTime = _defaultToLocalTime,
  });

  final BadgeRunFacts currentRun;
  final List<BadgeRunFacts> priorCompletedRuns;
  final Set<String> globallyEarnedBadgeIds;
  final Set<String> currentRunBadgeIds;
  final LocalTimeConverter toLocalTime;
}

class BadgeEvaluator {
  const BadgeEvaluator();

  static const double first5kMeters = 5000;

  List<BadgeDefinition> evaluate(BadgeEvaluationContext context) {
    final awards = <BadgeDefinition>[];

    void addGlobalOnce(BadgeDefinition badge, bool condition) {
      if (!condition) {
        return;
      }
      if (context.globallyEarnedBadgeIds.contains(badge.id) ||
          context.currentRunBadgeIds.contains(badge.id)) {
        return;
      }
      awards.add(badge);
    }

    addGlobalOnce(
      BadgeDefinition.first5k,
      context.currentRun.distanceMeters >= first5kMeters &&
          !context.priorCompletedRuns.any(
            (run) => run.distanceMeters >= first5kMeters,
          ),
    );

    if (_isLongestAdventure(context) &&
        !context.currentRunBadgeIds.contains(
          BadgeDefinition.longestAdventure.id,
        )) {
      awards.add(BadgeDefinition.longestAdventure);
    }

    addGlobalOnce(
      BadgeDefinition.earlyBird,
      _isEarlyBird(
        context.toLocalTime(context.currentRun.startedAtUtc.toUtc()),
      ),
    );

    addGlobalOnce(
      BadgeDefinition.rainyRun,
      context.currentRun.weather == RunWeather.rainy,
    );

    addGlobalOnce(
      BadgeDefinition.tenthAdventure,
      context.priorCompletedRuns.length == 9,
    );

    return awards;
  }

  static bool _isLongestAdventure(BadgeEvaluationContext context) {
    if (context.currentRun.distanceMeters <= 0) {
      return false;
    }
    if (context.priorCompletedRuns.isEmpty) {
      return true;
    }

    final previousLongest = context.priorCompletedRuns
        .map((run) => run.distanceMeters)
        .reduce((a, b) => a > b ? a : b);
    return context.currentRun.distanceMeters > previousLongest;
  }

  static bool _isEarlyBird(DateTime localStartedAt) {
    final seconds =
        localStartedAt.hour * 3600 +
        localStartedAt.minute * 60 +
        localStartedAt.second;
    return seconds >= 4 * 3600 && seconds < 7 * 3600;
  }
}

DateTime _defaultToLocalTime(DateTime utc) => utc.toLocal();
