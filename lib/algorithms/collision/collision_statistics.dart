import 'collision_pair.dart';
import 'collision_result.dart';

/// Immutable view of the live Road Rush statistics. Every field is derived from
/// [CollisionResult]s produced by real gameplay frames.
class CollisionStatsSnapshot {
  const CollisionStatsSnapshot({
    this.activeVehicles = 0,
    this.candidatePairs = 0,
    this.aabbChecks = 0,
    this.actualCollisions = 0,
    this.collisionEvents = 0,
    this.occupiedCells = 0,
    this.queriedCells = 0,
    this.lastMicros = 0,
    this.averageMicros = 0,
    this.maxMicros = 0,
    this.framesSampled = 0,
  });

  /// Latest frame: AABBs given to the algorithm (player + traffic).
  final int activeVehicles;

  /// Latest frame: pairs produced by candidate generation.
  final int candidatePairs;

  /// Latest frame: AABB intersection tests executed (one per candidate).
  final int aabbChecks;

  /// Latest frame: pairs whose AABBs actually intersect.
  final int actualCollisions;

  /// Session total of distinct contact onsets (a pair that was not colliding on
  /// the previous frame but is now). Lets brief contacts be counted even when
  /// the per-frame number has already dropped back to zero.
  final int collisionEvents;

  /// Latest frame (Spatial Grid): cells holding at least one vehicle. Zero for Brute Force.
  final int occupiedCells;

  /// Latest frame (Spatial Grid): cells shared by 2+ vehicles. Zero for Brute Force.
  final int queriedCells;

  /// Latest frame algorithm time, rolling-window mean, and window maximum (µs).
  final double lastMicros, averageMicros, maxMicros;

  /// Number of frames currently contributing to the timing window.
  final int framesSampled;
}

/// Accumulates per-frame results into a snapshot without allocating on the
/// per-frame path (the snapshot object is only built on request).
class CollisionStatisticsCollector {
  CollisionStatisticsCollector({int windowSize = 120}) : _window = List<double>.filled(windowSize, 0), assert(windowSize > 0);

  final List<double> _window;
  int _filled = 0, _cursor = 0;
  double _sum = 0, _last = 0;
  int _vehicles = 0, _candidates = 0, _aabb = 0, _collisions = 0, _occupied = 0, _queried = 0, _events = 0;
  Set<CollisionPair> _previousConfirmed = const {};

  int get framesSampled => _filled;

  /// Records one gameplay frame's result.
  void record(CollisionResult result) {
    _vehicles = result.vehicleCount;
    _candidates = result.candidateCount;
    _aabb = result.aabbTests;
    _collisions = result.collisionCount;
    _occupied = result.occupiedCellCount;
    _queried = result.queriedCellCount;
    for (final pair in result.confirmed) {
      if (!_previousConfirmed.contains(pair)) _events++;
    }
    _previousConfirmed = result.confirmed; // already unmodifiable; no copy needed
    final micros = result.elapsedMicrosExact;
    if (_filled == _window.length) {
      _sum -= _window[_cursor];
    } else {
      _filled++;
    }
    _window[_cursor] = micros;
    _sum += micros;
    _cursor = (_cursor + 1) % _window.length;
    _last = micros;
  }

  /// Clears the timing window only. Used when the algorithm changes so that the
  /// average describes a single algorithm; session counters are kept.
  void resetTiming() {
    _filled = 0; _cursor = 0; _sum = 0; _last = 0;
  }

  /// Clears everything, for a new run.
  void reset() {
    resetTiming();
    _vehicles = 0; _candidates = 0; _aabb = 0; _collisions = 0; _occupied = 0; _queried = 0; _events = 0;
    _previousConfirmed = const {};
  }

  CollisionStatsSnapshot snapshot() {
    var peak = 0.0;
    for (var i = 0; i < _filled; i++) {
      if (_window[i] > peak) peak = _window[i];
    }
    return CollisionStatsSnapshot(
      activeVehicles: _vehicles, candidatePairs: _candidates, aabbChecks: _aabb, actualCollisions: _collisions,
      collisionEvents: _events, occupiedCells: _occupied, queriedCells: _queried,
      lastMicros: _last, averageMicros: _filled == 0 ? 0 : _sum / _filled, maxMicros: peak, framesSampled: _filled,
    );
  }
}
