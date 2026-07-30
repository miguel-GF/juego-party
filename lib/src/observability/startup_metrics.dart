class StartupMetrics {
  StartupMetrics._(this._stopwatch);

  factory StartupMetrics.start() => StartupMetrics._(Stopwatch()..start());

  final Stopwatch _stopwatch;
  Duration? _homeInteractiveDuration;

  Duration markHomeInteractive() {
    return _homeInteractiveDuration ??= _stopwatch.elapsed;
  }

  Duration? get homeInteractiveDuration => _homeInteractiveDuration;
}
