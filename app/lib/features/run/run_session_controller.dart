import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/geo_math.dart';
import '../../core/geo/geo_point.dart';
import '../../core/geo/route_filter.dart';
import '../../core/run_timer.dart';
import '../../data/repository/run_repository.dart';
import 'location_service.dart';

final runSessionControllerProvider =
    NotifierProvider<RunSessionController, RunSessionState>(
      RunSessionController.new,
    );

enum RunSessionStatus { idle, preparing, running, paused, finishing, finished }

class RunSessionController extends Notifier<RunSessionState> {
  static const Duration _finishShutdownTimeout = Duration(seconds: 2);

  final RouteFilter _routeFilter = const RouteFilter();
  final RunTimer _timer = RunTimer();

  StreamSubscription<RunLocation>? _locationSubscription;
  Timer? _ticker;
  Future<void> _pendingPointWrite = Future.value();

  String? _runId;
  DateTime? _startedAt;
  DateTime? _lastLocationAt;
  int _nextSeq = 0;
  double _distanceMeters = 0;
  GeoPoint? _lastValidPoint;
  bool _skipDistanceForNextValidPoint = false;
  bool _isFinishing = false;
  List<GeoPoint> _allPoints = const [];
  List<GeoPoint> _validPoints = const [];
  List<List<GeoPoint>> _validSegments = const [];

  @override
  RunSessionState build() {
    ref.onDispose(_dispose);
    return const RunSessionState();
  }

  Future<LocationReadiness> start() async {
    if (state.isActive) {
      return LocationReadiness.ready;
    }

    state = const RunSessionState(status: RunSessionStatus.preparing);
    final readiness = await ref.read(locationServiceProvider).ensureReady();
    if (readiness != LocationReadiness.ready) {
      state = RunSessionState(
        status: RunSessionStatus.idle,
        locationReadiness: readiness,
        message: _messageForReadiness(readiness),
      );
      return readiness;
    }

    final now = DateTime.now().toUtc();
    final runId = await ref
        .read(runRepositoryProvider)
        .createRun(startedAt: now);
    _resetInMemoryRun();
    _runId = runId;
    _startedAt = now;
    _timer.start(now);
    _startLocationSubscription();
    _startTicker();
    _emit(status: RunSessionStatus.running);

    return LocationReadiness.ready;
  }

  Future<bool> restore(String runId) async {
    final details = await ref
        .read(runRepositoryProvider)
        .restoreIncompleteRun(runId);
    if (details == null) {
      return false;
    }

    final now = DateTime.now().toUtc();
    _resetInMemoryRun();
    _runId = runId;
    _startedAt = details.summary.startedAt.toUtc();
    _allPoints = details.routePoints.map((point) => point.point).toList();
    _validPoints = details.validPoints;
    _validSegments = _validPoints.isEmpty ? const [] : [_validPoints];
    _lastValidPoint = _validPoints.isEmpty ? null : _validPoints.last;
    _skipDistanceForNextValidPoint = true;
    _nextSeq = details.routePoints.isEmpty
        ? 0
        : details.routePoints.last.seq + 1;
    _distanceMeters = details.summary.distanceMeters;
    _timer.restore(
      runningSince: now,
      elapsedBeforePause: details.summary.duration,
      paused: false,
    );
    _startLocationSubscription();
    _startTicker();
    _emit(status: RunSessionStatus.running);

    return true;
  }

  void pause() {
    if (state.status != RunSessionStatus.running) {
      return;
    }
    _timer.pause(DateTime.now().toUtc());
    _skipDistanceForNextValidPoint = true;
    _emit(status: RunSessionStatus.paused);
  }

  void resume() {
    if (state.status != RunSessionStatus.paused) {
      return;
    }
    _timer.resume(DateTime.now().toUtc());
    _skipDistanceForNextValidPoint = true;
    _emit(status: RunSessionStatus.running);
  }

  Future<RunDetails?> finish({required bool saveRun}) async {
    if (_runId == null || !state.isActive) {
      return null;
    }

    final runId = _runId!;
    final finishedAt = DateTime.now().toUtc();
    _isFinishing = true;
    final duration = _timer.stop(finishedAt);
    _ticker?.cancel();
    _ticker = null;
    state = state.copyWith(
      status: RunSessionStatus.finishing,
      elapsed: duration,
    );

    await _stopLocationSubscription();
    await _waitForPendingPointWrite();

    if (!saveRun) {
      await ref.read(runRepositoryProvider).discardRun(runId);
      _resetInMemoryRun();
      state = const RunSessionState();
      return null;
    }

    await ref
        .read(runRepositoryProvider)
        .completeRun(
          runId: runId,
          finishedAt: finishedAt,
          duration: duration,
          distanceMeters: _distanceMeters,
          validPoints: _validPoints,
          validSegments: _validSegments,
        );
    final details = await ref.read(runRepositoryProvider).getRunDetails(runId);
    _emit(status: RunSessionStatus.finished);

    return details;
  }

  Future<void> discardCurrentRun() async {
    final runId = _runId;
    _isFinishing = true;
    _timer.stop(DateTime.now().toUtc());
    _ticker?.cancel();
    _ticker = null;
    await _stopLocationSubscription();
    await _waitForPendingPointWrite();
    if (runId != null) {
      await ref.read(runRepositoryProvider).discardRun(runId);
    }
    _resetInMemoryRun();
    state = const RunSessionState();
  }

  Future<void> openLocationSettings() {
    return ref.read(locationServiceProvider).openLocationSettings();
  }

  Future<void> openAppSettings() {
    return ref.read(locationServiceProvider).openAppSettings();
  }

  void _startLocationSubscription() {
    _locationSubscription?.cancel();
    _locationSubscription = ref
        .read(locationServiceProvider)
        .watchLocation()
        .listen(
          _queueLocation,
          onError: (Object error) {
            state = state.copyWith(message: 'GPSの取得に失敗しました');
          },
        );
  }

  void _queueLocation(RunLocation location) {
    _pendingPointWrite = _pendingPointWrite
        .catchError((Object _) {})
        .then<void>((_) => _recordLocation(location))
        .catchError((Object _) {});
  }

  Future<void> _recordLocation(RunLocation location) async {
    final runId = _runId;
    if (runId == null || _isFinishing) {
      return;
    }

    _lastLocationAt = location.recordedAt;
    if (state.status == RunSessionStatus.paused) {
      _emit(status: RunSessionStatus.paused);
      return;
    }

    final point = location.toGeoPoint();
    final isValid = _routeFilter.accepts(point, _lastValidPoint);
    _allPoints = [..._allPoints, point];

    if (isValid) {
      final startsNewSegment =
          _skipDistanceForNextValidPoint && _lastValidPoint != null;
      if (_lastValidPoint != null && !_skipDistanceForNextValidPoint) {
        _distanceMeters += GeoMath.distanceMeters(_lastValidPoint!, point);
      }
      _lastValidPoint = point;
      _skipDistanceForNextValidPoint = false;
      _validPoints = [..._validPoints, point];
      _validSegments = _appendToSegments(
        _validSegments,
        point,
        startsNewSegment: startsNewSegment,
      );
    }

    await ref
        .read(runRepositoryProvider)
        .insertRoutePoint(
          runId: runId,
          seq: _nextSeq,
          point: point,
          isValid: isValid,
        );
    if (_runId != runId || _isFinishing) {
      return;
    }
    _nextSeq++;

    await ref
        .read(runRepositoryProvider)
        .updateRunProgress(
          runId: runId,
          duration: _timer.elapsed(DateTime.now().toUtc()),
          distanceMeters: _distanceMeters,
        );
    if (_runId != runId || _isFinishing) {
      return;
    }
    _emit(status: RunSessionStatus.running);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (state.isActive) {
        _emit(status: state.status);
      }
    });
  }

  Future<void> _stopLocationSubscription() async {
    final subscription = _locationSubscription;
    _locationSubscription = null;
    if (subscription == null) {
      return;
    }

    try {
      await subscription.cancel().timeout(_finishShutdownTimeout);
    } on TimeoutException {
      // FINISHの保存とREPLAY遷移を最優先し、購読停止の応答待ちで固まらせない。
    } on Object {
      // プラットフォームチャネル側の停止失敗はRUN完了処理へ波及させない。
    }
  }

  Future<void> _waitForPendingPointWrite() async {
    try {
      await _pendingPointWrite.timeout(_finishShutdownTimeout);
    } on TimeoutException {
      // 測位点の逐次保存が戻らない場合も、RUN完了処理を先へ進める。
    } on Object {
      // 保存済みの点とメモリ上の距離で完了処理を続行する。
    }
  }

  void _emit({required RunSessionStatus status}) {
    final elapsed = _timer.elapsed(DateTime.now().toUtc());
    final avgPace = _distanceMeters <= 0
        ? null
        : elapsed.inSeconds / (_distanceMeters / 1000);
    final now = DateTime.now().toUtc();
    final gpsSearching =
        status == RunSessionStatus.running &&
        _lastLocationAt != null &&
        now.difference(_lastLocationAt!).inSeconds >= 10;

    state = RunSessionState(
      status: status,
      runId: _runId,
      startedAt: _startedAt,
      elapsed: elapsed,
      distanceMeters: _distanceMeters,
      avgPaceSecondsPerKm: avgPace,
      routePoints: _allPoints,
      validPoints: _validPoints,
      routeSegments: _validSegments,
      lastLocationAt: _lastLocationAt,
      gpsSearching: gpsSearching,
    );
  }

  void _resetInMemoryRun() {
    _timer.reset();
    _runId = null;
    _startedAt = null;
    _lastLocationAt = null;
    _nextSeq = 0;
    _distanceMeters = 0;
    _lastValidPoint = null;
    _skipDistanceForNextValidPoint = false;
    _isFinishing = false;
    _allPoints = const [];
    _validPoints = const [];
    _validSegments = const [];
    _pendingPointWrite = Future.value();
  }

  static List<List<GeoPoint>> _appendToSegments(
    List<List<GeoPoint>> segments,
    GeoPoint point, {
    required bool startsNewSegment,
  }) {
    if (segments.isEmpty || startsNewSegment) {
      return [
        ...segments.map((segment) => List<GeoPoint>.unmodifiable(segment)),
        [point],
      ];
    }

    return [
      for (var i = 0; i < segments.length; i++)
        if (i == segments.length - 1)
          [...segments[i], point]
        else
          List<GeoPoint>.unmodifiable(segments[i]),
    ];
  }

  void _dispose() {
    _locationSubscription?.cancel();
    _ticker?.cancel();
  }

  static String _messageForReadiness(LocationReadiness readiness) {
    return switch (readiness) {
      LocationReadiness.serviceDisabled => '位置情報サービスがオフです',
      LocationReadiness.denied => '位置情報の許可が必要です',
      LocationReadiness.deniedForever => '設定アプリで位置情報を許可してください',
      LocationReadiness.unavailable => '位置情報を利用できません',
      LocationReadiness.ready => '',
    };
  }
}

class RunSessionState {
  const RunSessionState({
    this.status = RunSessionStatus.idle,
    this.runId,
    this.startedAt,
    this.elapsed = Duration.zero,
    this.distanceMeters = 0,
    this.avgPaceSecondsPerKm,
    this.routePoints = const [],
    this.validPoints = const [],
    this.routeSegments = const [],
    this.lastLocationAt,
    this.gpsSearching = false,
    this.locationReadiness,
    this.message,
  });

  final RunSessionStatus status;
  final String? runId;
  final DateTime? startedAt;
  final Duration elapsed;
  final double distanceMeters;
  final double? avgPaceSecondsPerKm;
  final List<GeoPoint> routePoints;
  final List<GeoPoint> validPoints;
  final List<List<GeoPoint>> routeSegments;
  final DateTime? lastLocationAt;
  final bool gpsSearching;
  final LocationReadiness? locationReadiness;
  final String? message;

  bool get isActive =>
      status == RunSessionStatus.running ||
      status == RunSessionStatus.paused ||
      status == RunSessionStatus.finishing;

  bool get isShortRun =>
      distanceMeters <= 0 || elapsed < const Duration(seconds: 30);

  RunSessionState copyWith({
    RunSessionStatus? status,
    String? runId,
    DateTime? startedAt,
    Duration? elapsed,
    double? distanceMeters,
    double? avgPaceSecondsPerKm,
    List<GeoPoint>? routePoints,
    List<GeoPoint>? validPoints,
    List<List<GeoPoint>>? routeSegments,
    DateTime? lastLocationAt,
    bool? gpsSearching,
    LocationReadiness? locationReadiness,
    String? message,
  }) {
    return RunSessionState(
      status: status ?? this.status,
      runId: runId ?? this.runId,
      startedAt: startedAt ?? this.startedAt,
      elapsed: elapsed ?? this.elapsed,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      avgPaceSecondsPerKm: avgPaceSecondsPerKm ?? this.avgPaceSecondsPerKm,
      routePoints: routePoints ?? this.routePoints,
      validPoints: validPoints ?? this.validPoints,
      routeSegments: routeSegments ?? this.routeSegments,
      lastLocationAt: lastLocationAt ?? this.lastLocationAt,
      gpsSearching: gpsSearching ?? this.gpsSearching,
      locationReadiness: locationReadiness ?? this.locationReadiness,
      message: message ?? this.message,
    );
  }
}
