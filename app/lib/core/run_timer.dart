enum RunTimerStatus { idle, running, paused, stopped }

class RunTimer {
  RunTimer();

  RunTimerStatus _status = RunTimerStatus.idle;
  Duration _elapsedBeforePause = Duration.zero;
  DateTime? _runningSince;

  RunTimerStatus get status => _status;

  bool get isRunning => _status == RunTimerStatus.running;

  bool get isPaused => _status == RunTimerStatus.paused;

  void start(DateTime now) {
    _elapsedBeforePause = Duration.zero;
    _runningSince = now;
    _status = RunTimerStatus.running;
  }

  void restore({
    required DateTime runningSince,
    required Duration elapsedBeforePause,
    required bool paused,
  }) {
    _runningSince = paused ? null : runningSince;
    _elapsedBeforePause = _nonNegative(elapsedBeforePause);
    _status = paused ? RunTimerStatus.paused : RunTimerStatus.running;
  }

  void pause(DateTime now) {
    if (_status != RunTimerStatus.running || _runningSince == null) {
      return;
    }
    _elapsedBeforePause += _nonNegative(now.difference(_runningSince!));
    _runningSince = null;
    _status = RunTimerStatus.paused;
  }

  void resume(DateTime now) {
    if (_status != RunTimerStatus.paused) {
      return;
    }
    _runningSince = now;
    _status = RunTimerStatus.running;
  }

  Duration stop(DateTime now) {
    final total = elapsed(now);
    _elapsedBeforePause = total;
    _runningSince = null;
    _status = RunTimerStatus.stopped;
    return total;
  }

  Duration elapsed(DateTime now) {
    if (_status == RunTimerStatus.running && _runningSince != null) {
      return _elapsedBeforePause + _nonNegative(now.difference(_runningSince!));
    }
    return _elapsedBeforePause;
  }

  void reset() {
    _status = RunTimerStatus.idle;
    _elapsedBeforePause = Duration.zero;
    _runningSince = null;
  }

  static Duration _nonNegative(Duration duration) {
    return duration.isNegative ? Duration.zero : duration;
  }
}
