import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/collision_provider.dart';
import '../simulation/engine/road_rush_game_engine.dart';
import '../simulation/models/road_rush_game_state.dart';

class RoadRushGameProvider extends ChangeNotifier {
  RoadRushGameProvider({RoadRushGameEngine? engine}) : engine = engine ?? RoadRushGameEngine() {
    _loadBestScore();
  }
  static const _bestScoreKey = 'algorithm_arena_road_rush_best_score';
  final RoadRushGameEngine engine;
  int bestScore = 0;
  bool _disposed = false;
  int get score => engine.score;
  int get coins => engine.coinsCollected;
  double get distanceMeters => engine.distanceMeters;
  double get speedKmh => engine.speedKmh;
  int get difficulty => engine.difficulty;
  RoadRushPhase get phase => engine.phase;
  List<RoadRushCoin> get collectibles => engine.collectibles;
  List<CoinBurst> get coinBursts => engine.coinBursts;
  int get activeVehicleCount => engine.traffic.length + 1;

  void resize(double width, double height) { engine.resize(width, height); notifyListeners(); }
  void start() { engine.start(); notifyListeners(); }
  void pause() { engine.pause(); notifyListeners(); }
  void resume() { engine.resume(); notifyListeners(); }
  void restart() { engine.restart(); notifyListeners(); }
  void mainMenu() { engine.mainMenu(); notifyListeners(); }
  void setSteering({required bool left, required bool right}) { engine.setSteering(left: left, right: right); }
  void movePlayerBy(double delta) { engine.movePlayerBy(delta); notifyListeners(); }
  void moveOneLane(int direction) { engine.moveOneLane(direction); notifyListeners(); }

  void tick(double deltaSeconds, CollisionProvider collisionProvider) {
    if (engine.phase != RoadRushPhase.playing) return;
    engine.advance(deltaSeconds);
    final result = collisionProvider.update(engine.collisionVehicles);
    final playerHit = result?.confirmed.any((pair) => pair.lowId == RoadRushGameEngine.playerId || pair.highId == RoadRushGameEngine.playerId) ?? false;
    if (playerHit) {
      engine.crash();
      collisionProvider.publishStatistics();
      if (engine.score > bestScore) {
        bestScore = engine.score;
        _saveBestScore(bestScore);
      }
    }
    notifyListeners();
  }

  Future<void> _loadBestScore() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final loaded = preferences.getInt(_bestScoreKey) ?? 0;
      if (loaded != bestScore && !_disposed) { bestScore = loaded; notifyListeners(); }
    } catch (_) {
      // The game remains playable if local preferences are unavailable.
    }
  }
  Future<void> _saveBestScore(int value) async {
    try { final preferences = await SharedPreferences.getInstance(); await preferences.setInt(_bestScoreKey, value); } catch (_) { }
  }
  @override
  void dispose() { _disposed = true; super.dispose(); }
}
