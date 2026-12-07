import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/algorithms/collision/aabb.dart';
import 'package:algorithm_visualizer/algorithms/collision/brute_force.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_pair.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_result.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_statistics.dart';
import 'package:algorithm_visualizer/algorithms/collision/spatial_grid.dart';

CollisionResult _fake({required double micros, Set<CollisionPair> confirmed = const {}, int vehicles = 4}) =>
    CollisionResult(candidates: [CollisionPair(0, 1), CollisionPair(0, 2)], confirmed: confirmed, aabbTests: 2, elapsedMicros: micros.round(), elapsedMicrosExact: micros, vehicleCount: vehicles);

void main() {
  test('starts empty and reports zero timing', () {
    final s = CollisionStatisticsCollector().snapshot();
    expect(s.activeVehicles, 0);
    expect(s.averageMicros, 0);
    expect(s.framesSampled, 0);
  });

  test('copies counters from the latest real collision result', () {
    final boxes = {
      0: const Aabb(left: 0, top: 0, width: 10, height: 10),
      1: const Aabb(left: 5, top: 5, width: 10, height: 10),
      2: const Aabb(left: 200, top: 200, width: 10, height: 10),
    };
    final collector = CollisionStatisticsCollector();
    final brute = const BruteForceCollision().run(boxes);
    collector.record(brute);
    var s = collector.snapshot();
    expect(s.activeVehicles, 3);
    expect(s.candidatePairs, 3);
    expect(s.aabbChecks, 3);
    expect(s.actualCollisions, 1);
    expect(s.occupiedCells, 0); // no grid in Brute Force

    final grid = const SpatialGridCollision().run(boxes, cellSize: 64);
    collector.record(grid);
    s = collector.snapshot();
    expect(s.candidatePairs, grid.candidateCount);
    expect(s.aabbChecks, grid.aabbTests);
    expect(s.occupiedCells, grid.occupiedCellCount);
    expect(s.queriedCells, grid.queriedCellCount);
    expect(s.lastMicros, grid.elapsedMicrosExact);
  });

  test('timing window reports mean, last, and peak and discards the oldest samples', () {
    final collector = CollisionStatisticsCollector(windowSize: 3);
    for (final micros in [10.0, 20.0, 30.0]) {
      collector.record(_fake(micros: micros));
    }
    var s = collector.snapshot();
    expect(s.averageMicros, closeTo(20, 1e-9));
    expect(s.maxMicros, 30);
    expect(s.framesSampled, 3);
    collector.record(_fake(micros: 90)); // evicts 10 -> window 20, 30, 90
    s = collector.snapshot();
    expect(s.averageMicros, closeTo(140 / 3, 1e-9));
    expect(s.lastMicros, 90);
    expect(s.maxMicros, 90);
    expect(s.framesSampled, 3);
  });

  test('counts contact onsets, not frames spent in contact', () {
    final collector = CollisionStatisticsCollector();
    final hit = {CollisionPair(0, 1)};
    collector.record(_fake(micros: 1));
    collector.record(_fake(micros: 1, confirmed: hit));
    collector.record(_fake(micros: 1, confirmed: hit));
    expect(collector.snapshot().collisionEvents, 1);
    expect(collector.snapshot().actualCollisions, 1);
    collector.record(_fake(micros: 1)); // contact ends
    collector.record(_fake(micros: 1, confirmed: hit)); // new onset
    expect(collector.snapshot().collisionEvents, 2);
    expect(collector.snapshot().actualCollisions, 1);
  });

  test('resetTiming keeps session counters; reset clears everything', () {
    final collector = CollisionStatisticsCollector();
    collector.record(_fake(micros: 50, confirmed: {CollisionPair(0, 1)}));
    collector.resetTiming();
    var s = collector.snapshot();
    expect(s.framesSampled, 0);
    expect(s.averageMicros, 0);
    expect(s.collisionEvents, 1);
    collector.reset();
    s = collector.snapshot();
    expect(s.collisionEvents, 0);
    expect(s.activeVehicles, 0);
    expect(s.candidatePairs, 0);
  });
}
