import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_engine.dart';
import 'package:algorithm_visualizer/providers/collision_provider.dart';
import 'package:algorithm_visualizer/providers/road_rush_game_provider.dart';
import 'package:algorithm_visualizer/simulation/engine/road_rush_game_engine.dart';
import 'package:algorithm_visualizer/simulation/models/road_rush_game_state.dart';

void main() {
  test('player steering is smooth and road boundaries are enforced', () {
    final game = RoadRushGameEngine();
    game.resize(400, 600);
    game.start();
    final startX = game.playerX;
    game.setSteering(left: true, right: false);
    game.advance(.05);
    expect(game.playerX, lessThan(startX));
    game.movePlayerBy(-10000);
    expect(game.playerX, game.roadLeft);
    game.setSteering(left: false, right: true);
    game.advance(.05);
    expect(game.playerX, greaterThan(game.roadLeft));
    game.movePlayerBy(10000);
    expect(game.playerX + game.playerWidth, game.roadLeft + game.roadWidth);
  });

  test('pause freezes progression and restart resets the session', () {
    final game = RoadRushGameEngine();
    game.start();
    for (var i = 0; i < 20; i++) { game.advance(.05); }
    expect(game.distanceMeters, greaterThan(0));
    final distance = game.distanceMeters;
    game.pause();
    game.advance(.05);
    expect(game.distanceMeters, distance);
    expect(game.phase, RoadRushPhase.paused);
    game.resume();
    game.advance(.05);
    expect(game.distanceMeters, greaterThan(distance));
    game.restart();
    expect(game.phase, RoadRushPhase.playing);
    expect(game.score, 0);
    expect(game.distanceMeters, 0);
    expect(game.coinsCollected, 0);
    expect(game.traffic, isEmpty);
  });

  test('traffic spawns, moves, and is removed after leaving the visible world', () {
    final game = RoadRushGameEngine(seed: 2);
    game.resize(400, 600);
    game.start();
    for (var i = 0; i < 35; i++) { game.advance(.05); }
    expect(game.traffic, isNotEmpty);
    final firstY = game.traffic.first.y;
    game.advance(.05);
    expect(game.traffic.first.y, greaterThan(firstY));
    game.addTrafficForScenario(lane: 0, y: 1000);
    for (var i = 0; i < 20; i++) { game.advance(.05); }
    expect(game.traffic.any((car) => car.y > game.height + game.playerHeight), isFalse);
  });

  test('collecting a coin updates counters, score, and creates a short effect', () {
    final game = RoadRushGameEngine();
    game.start();
    const lane = 2;
    game.movePlayerBy(game.roadLeft + game.laneWidth * 2.5 - game.playerCenterX);
    game.addCoinForScenario(lane: lane, y: game.playerY);
    game.advance(.016);
    expect(game.coinsCollected, 1);
    expect(game.score, greaterThanOrEqualTo(100));
    expect(game.coinBursts, isNotEmpty);
    for (var i = 0; i < 12; i++) { game.advance(.05); }
    expect(game.coinBursts, isEmpty);
  });

  test('difficulty rises with distance and traffic interval decreases', () {
    final game = RoadRushGameEngine();
    game.start();
    final initialInterval = game.spawnInterval;
    game.distanceMeters = 900;
    game.advance(.016);
    expect(game.difficulty, greaterThan(1));
    expect(game.spawnInterval, lessThan(initialInterval));
    expect(game.score, greaterThan(0));
  });

  test('selected collision algorithm can end the active run on player impact', () {
    SharedPreferences.setMockInitialValues({});
    for (final algorithm in [CollisionAlgorithm.bruteForce, CollisionAlgorithm.spatialGrid]) {
      final engine = RoadRushGameEngine();
      engine.resize(400, 600);
      engine.restart();
      engine.movePlayerBy(engine.roadLeft + engine.laneWidth * 2.5 - engine.playerCenterX);
      engine.addTrafficForScenario(lane: 2, y: engine.playerY);
      final game = RoadRushGameProvider(engine: engine);
      final collision = CollisionProvider()..setAlgorithm(algorithm);
      game.tick(.016, collision);
      expect(game.phase, RoadRushPhase.gameOver);
      expect(collision.selectedResult?.collisionCount, 1);
      game.restart();
      expect(game.phase, RoadRushPhase.playing);
      expect(game.score, 0);
      game.dispose();
      collision.dispose();
    }
  });
}
