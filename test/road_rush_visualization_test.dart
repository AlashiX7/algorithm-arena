import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_engine.dart';
import 'package:algorithm_visualizer/providers/collision_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_game_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_visualization_provider.dart';
import 'package:algorithm_visualizer/simulation/engine/road_rush_game_engine.dart';
import 'package:algorithm_visualizer/simulation/models/road_rush_game_state.dart';
import 'package:algorithm_visualizer/simulation/models/road_rush_visualization.dart';

/// Deterministic headless run of the real engine + collision provider.
class _Run {
  _Run({this.algorithm = CollisionAlgorithm.spatialGrid, this.viz}) {
    SharedPreferences.setMockInitialValues({});
    engine = RoadRushGameEngine(seed: 99)..resize(400, 600);
    engine.restart();
    game = RoadRushGameProvider(engine: engine);
    collision = CollisionProvider()..setAlgorithm(algorithm);
    viz?.call(visualization);
  }
  final CollisionAlgorithm algorithm;
  final void Function(RoadRushVisualizationProvider)? viz;
  final visualization = RoadRushVisualizationProvider();
  late final RoadRushGameEngine engine;
  late final RoadRushGameProvider game;
  late final CollisionProvider collision;
  int ticks = 0;
  int? crashTick;

  /// Steers toward the nearest lane center so runs last long enough to be meaningful.
  void step({CollisionAlgorithm? switchTo}) {
    if (switchTo != null) collision.switchAlgorithm(switchTo, engine.collisionVehicles);
    if (game.phase != RoadRushPhase.playing) return;
    final wobble = (ticks ~/ 40) % 2 == 0 ? -1.0 : 1.0;
    engine.movePlayerBy(wobble * 1.5);
    game.tick(.016, collision);
    ticks++;
    if (game.phase == RoadRushPhase.gameOver) crashTick ??= ticks;
  }

  void dispose() { game.dispose(); collision.dispose(); visualization.dispose(); }
}

String _fingerprint(_Run r) => '${r.game.phase}|${r.crashTick}|${r.engine.score}|${r.engine.distanceMeters.toStringAsFixed(4)}|${r.engine.traffic.length}|${r.engine.playerX.toStringAsFixed(4)}';

void main() {
  group('visualization settings', () {
    test('defaults enable boxes, collision highlights, and statistics only', () {
      final viz = RoadRushVisualizationProvider();
      expect({for (final o in VisualizationOption.values) if (viz.isEnabled(o)) o}, {VisualizationOption.boundingBoxes, VisualizationOption.collisionHighlights, VisualizationOption.statistics});
      viz.dispose();
    });

    test('every option toggles independently and notifies only on change', () {
      final viz = RoadRushVisualizationProvider();
      var notifications = 0;
      viz.addListener(() => notifications++);
      for (final option in VisualizationOption.values) {
        final before = {for (final o in VisualizationOption.values) o: viz.isEnabled(o)};
        viz.toggle(option);
        expect(viz.isEnabled(option), !before[option]!);
        for (final other in VisualizationOption.values.where((o) => o != option)) {
          expect(viz.isEnabled(other), before[other], reason: '$other changed when $option toggled');
        }
      }
      expect(notifications, VisualizationOption.values.length);
      viz.setEnabled(VisualizationOption.spatialGrid, viz.isEnabled(VisualizationOption.spatialGrid)); // no-op
      expect(notifications, VisualizationOption.values.length);
      viz.dispose();
    });

    test('grid-only options are unavailable for Brute Force but keep their checked state', () {
      final viz = RoadRushVisualizationProvider(enabled: VisualizationOption.values);
      const gridOnly = [VisualizationOption.spatialGrid, VisualizationOption.occupiedCells, VisualizationOption.queriedCells, VisualizationOption.detectionZones];
      for (final option in VisualizationOption.values) {
        final grid = viz.isVisible(option, CollisionAlgorithm.spatialGrid);
        final brute = viz.isVisible(option, CollisionAlgorithm.bruteForce);
        expect(grid, isTrue);
        expect(brute, !gridOnly.contains(option), reason: '$option');
        expect(viz.isEnabled(option), isTrue);
      }
      viz.dispose();
    });

    test('disableAll clears every option', () {
      final viz = RoadRushVisualizationProvider(enabled: VisualizationOption.values)..disableAll();
      expect(VisualizationOption.values.any(viz.isEnabled), isFalse);
      viz.dispose();
    });
  });

  group('collision provider integration', () {
    test('exposes the exact AABBs and candidates used for the current frame', () {
      final run = _Run();
      run.engine.addTrafficForScenario(lane: 0, y: 100);
      run.engine.addTrafficForScenario(lane: 3, y: 120);
      final vehicles = run.engine.collisionVehicles;
      run.collision.update(vehicles);
      expect(run.collision.lastBounds.keys.toList(), [for (final v in vehicles) v.id]);
      for (final v in vehicles) {
        final box = run.collision.lastBounds[v.id]!;
        expect([box.left, box.top, box.width, box.height], [v.bounds.left, v.bounds.top, v.bounds.width, v.bounds.height]);
      }
      run.collision.setAlgorithm(CollisionAlgorithm.bruteForce);
      run.collision.update(vehicles);
      expect(run.collision.visualCandidates, run.collision.selectedResult!.candidates);
      expect(run.collision.visualCandidates, hasLength(3)); // 3 vehicles -> 3 pairs, straight from Brute Force
      run.dispose();
    });

    test('switching algorithm recomputes immediately, preserves game state, and keeps collisions identical', () {
      final run = _Run();
      run.engine.movePlayerBy(run.engine.roadLeft + run.engine.laneWidth * 2.5 - run.engine.playerCenterX);
      run.engine.addTrafficForScenario(lane: 2, y: run.engine.playerY);
      run.engine.addTrafficForScenario(lane: 0, y: 40);
      final before = (run.engine.score, run.engine.traffic.length, run.engine.playerX, run.engine.phase);
      final vehicles = run.engine.collisionVehicles;
      final grid = run.collision.switchAlgorithm(CollisionAlgorithm.spatialGrid, vehicles)!;
      final brute = run.collision.switchAlgorithm(CollisionAlgorithm.bruteForce, vehicles)!;
      expect(run.collision.algorithm, CollisionAlgorithm.bruteForce);
      expect(identical(run.collision.selectedResult, brute), isTrue);
      expect(brute.usesGrid, isFalse);
      expect(grid.usesGrid, isTrue);
      expect(brute.confirmed, grid.confirmed);
      expect(brute.collisionCount, 1);
      expect((run.engine.score, run.engine.traffic.length, run.engine.playerX, run.engine.phase), before);
      run.dispose();
    });

    test('statistics are throttled but never stale after publishStatistics', () {
      final run = _Run();
      run.engine.addTrafficForScenario(lane: 0, y: 50);
      var published = 0;
      run.collision.statistics.addListener(() => published++);
      final vehicles = run.engine.collisionVehicles;
      for (var i = 0; i < CollisionProvider.statsPublishInterval * 3; i++) {
        run.collision.update(vehicles);
      }
      expect(published, 3);
      run.collision.update(vehicles);
      run.collision.publishStatistics();
      final s = run.collision.statistics.value;
      expect(s.activeVehicles, 2);
      expect(s.candidatePairs, run.collision.selectedResult!.candidateCount);
      expect(s.aabbChecks, run.collision.selectedResult!.aabbTests);
      expect(s.occupiedCells, run.collision.selectedResult!.occupiedCellCount);
      expect(s.framesSampled, greaterThan(0));
      run.dispose();
    });

    test('algorithm change restarts the timing window but keeps the session collision total', () {
      final run = _Run();
      run.engine.movePlayerBy(run.engine.roadLeft + run.engine.laneWidth * 2.5 - run.engine.playerCenterX);
      run.engine.addTrafficForScenario(lane: 2, y: run.engine.playerY);
      final vehicles = run.engine.collisionVehicles;
      for (var i = 0; i < 5; i++) { run.collision.update(vehicles); }
      run.collision.publishStatistics();
      expect(run.collision.statistics.value.collisionEvents, 1);
      expect(run.collision.statistics.value.framesSampled, 5);
      run.collision.switchAlgorithm(CollisionAlgorithm.bruteForce, vehicles);
      expect(run.collision.statistics.value.framesSampled, 1);
      expect(run.collision.statistics.value.collisionEvents, 1);
      run.dispose();
    });

    test('reset clears results, bounds, and statistics', () {
      final run = _Run();
      run.collision.update(run.engine.collisionVehicles);
      run.collision.reset();
      expect(run.collision.selectedResult, isNull);
      expect(run.collision.lastBounds, isEmpty);
      expect(run.collision.statistics.value.framesSampled, 0);
      expect(run.collision.statistics.value.activeVehicles, 0);
      run.dispose();
    });
  });

  group('gameplay is independent of visualization', () {
    Future<String> play({CollisionAlgorithm algorithm = CollisionAlgorithm.spatialGrid, void Function(RoadRushVisualizationProvider)? viz, CollisionAlgorithm? switchTo, int switchAt = 120}) async {
      final run = _Run(algorithm: algorithm, viz: viz);
      for (var i = 0; i < 900 && run.game.phase == RoadRushPhase.playing; i++) {
        run.step(switchTo: i == switchAt ? switchTo : null);
      }
      final result = _fingerprint(run);
      run.dispose();
      return result;
    }

    test('all overlays on and all overlays off give identical runs', () async {
      final on = await play(viz: (v) { for (final o in VisualizationOption.values) { v.setEnabled(o, true); } });
      final off = await play(viz: (v) => v.disableAll());
      expect(on, off);
    });

    test('Brute Force and Spatial Grid give identical runs', () async {
      expect(await play(algorithm: CollisionAlgorithm.bruteForce), await play(algorithm: CollisionAlgorithm.spatialGrid));
    });

    test('switching algorithms mid-run does not change the outcome', () async {
      final baseline = await play(algorithm: CollisionAlgorithm.spatialGrid);
      expect(await play(algorithm: CollisionAlgorithm.spatialGrid, switchTo: CollisionAlgorithm.bruteForce), baseline);
      expect(await play(algorithm: CollisionAlgorithm.bruteForce, switchTo: CollisionAlgorithm.spatialGrid), baseline);
    });

    test('a long run produces real statistics from real frames', () async {
      final run = _Run();
      for (var i = 0; i < 200 && run.game.phase == RoadRushPhase.playing; i++) { run.step(); }
      run.collision.publishStatistics();
      final s = run.collision.statistics.value;
      expect(s.framesSampled, greaterThan(0));
      expect(s.activeVehicles, run.engine.traffic.length + 1);
      expect(s.averageMicros, greaterThanOrEqualTo(0));
      expect(run.collision.statistics.value.aabbChecks, run.collision.selectedResult!.aabbTests);
      run.dispose();
    });
  });

  group('collision, crash, and restart behavior', () {
    test('player crash publishes statistics and freezes a result that contains the collision', () {
      final run = _Run();
      run.engine.movePlayerBy(run.engine.roadLeft + run.engine.laneWidth * 2.5 - run.engine.playerCenterX);
      run.engine.addTrafficForScenario(lane: 2, y: run.engine.playerY);
      run.game.tick(.016, run.collision);
      expect(run.game.phase, RoadRushPhase.gameOver);
      final stats = run.collision.statistics.value;
      expect(stats.actualCollisions, 1);
      expect(stats.collisionEvents, 1);
      expect(run.collision.selectedResult!.confirmed, isNotEmpty);
      run.dispose();
    });

    test('restart then reset leaves no stale collision or statistics', () {
      final run = _Run();
      run.engine.movePlayerBy(run.engine.roadLeft + run.engine.laneWidth * 2.5 - run.engine.playerCenterX);
      run.engine.addTrafficForScenario(lane: 2, y: run.engine.playerY);
      run.game.tick(.016, run.collision);
      expect(run.game.phase, RoadRushPhase.gameOver);
      // The screen performs exactly these steps on Restart.
      run.game.restart();
      run.collision.reset();
      run.collision.update(run.engine.collisionVehicles);
      run.collision.publishStatistics();
      expect(run.game.phase, RoadRushPhase.playing);
      expect(run.collision.selectedResult!.collisionCount, 0);
      expect(run.collision.statistics.value.collisionEvents, 0);
      expect(run.collision.statistics.value.activeVehicles, 1);
      run.dispose();
    });

    test('collision detection stays active with every overlay disabled', () {
      final run = _Run(viz: (v) => v.disableAll());
      run.engine.movePlayerBy(run.engine.roadLeft + run.engine.laneWidth * 2.5 - run.engine.playerCenterX);
      run.engine.addTrafficForScenario(lane: 2, y: run.engine.playerY);
      run.game.tick(.016, run.collision);
      expect(run.game.phase, RoadRushPhase.gameOver);
      expect(run.collision.selectedResult!.collisionCount, 1);
      run.dispose();
    });
  });
}
