import 'dart:collection';
import 'dart:math';
import '../../algorithms/collision/aabb.dart';
import '../models/road_rush_game_state.dart';
import '../models/vehicle.dart';

/// Frame-rate independent arcade game simulation. Rendering and collision
/// candidate generation are intentionally handled outside this engine.
class RoadRushGameEngine {
  RoadRushGameEngine({int seed = 48017}) : _random = Random(seed) {
    _resetWorld();
  }

  static const int playerId = 0;
  static const int laneCount = 4;
  final Random _random;
  RoadRushPhase phase = RoadRushPhase.ready;
  double width = 440, height = 580;
  double roadLeft = 44, roadWidth = 352, laneWidth = 88;
  double playerWidth = 32, playerHeight = 52, playerY = 0, _playerX = 0;
  double roadOffset = 0, distanceMeters = 0, elapsedSeconds = 0;
  double scrollSpeed = 180, _trafficTimer = .65, _coinTimer = 2.1;
  int score = 0, coinsCollected = 0, difficulty = 1, _nextId = 1;
  bool _left = false, _right = false;
  final List<Vehicle> _traffic = [];
  final List<RoadRushCoin> _coins = [];
  final List<CoinBurst> _coinBursts = [];

  double get playerX => _playerX;
  double get playerCenterX => _playerX + playerWidth / 2;
  double get speedKmh => 82.0 + (distanceMeters / 18).floorToDouble();
  double get spawnInterval => max(.48, 1.42 - difficulty * .075).toDouble();
  // Read-only views (no per-call copy); the renderer reads these every frame.
  List<Vehicle> get traffic => UnmodifiableListView(_traffic);
  List<RoadRushCoin> get collectibles => UnmodifiableListView(_coins);
  List<CoinBurst> get coinBursts => UnmodifiableListView(_coinBursts);
  Vehicle get player => Vehicle(id: playerId, x: _playerX, y: playerY, width: playerWidth, height: playerHeight, speed: speedKmh, colorIndex: 0);
  /// Player (id 0) followed by traffic: the exact set handed to collision detection.
  List<Vehicle> get collisionVehicles => <Vehicle>[player, ..._traffic];

  void resize(double nextWidth, double nextHeight) {
    if (nextWidth <= 0 || nextHeight <= 0 || !nextWidth.isFinite || !nextHeight.isFinite) return;
    if ((width - nextWidth).abs() < 1 && (height - nextHeight).abs() < 1) return;
    final oldWidth = width;
    final oldHeight = height;
    final oldRoadLeft = roadLeft;
    final oldRoadWidth = roadWidth;
    final normalized = oldRoadWidth <= 0 ? .5 : ((playerCenterX - roadLeft) / oldRoadWidth).clamp(0.0, 1.0).toDouble();
    width = nextWidth;
    height = nextHeight;
    roadWidth = width * .82;
    roadLeft = (width - roadWidth) / 2;
    laneWidth = roadWidth / laneCount;
    playerWidth = min(laneWidth * .54, 36.0).toDouble();
    playerHeight = playerWidth * 1.58;
    playerY = height * .76;
    _playerX = roadLeft + normalized * roadWidth - playerWidth / 2;
    final horizontalScale = width / oldWidth;
    final verticalScale = height / oldHeight;
    for (var i = 0; i < _traffic.length; i++) {
      final car = _traffic[i];
      _traffic[i] = Vehicle(id: car.id, x: (car.x - oldRoadLeft) * horizontalScale + roadLeft, y: car.y * verticalScale, width: car.width * horizontalScale, height: car.height * verticalScale, speed: car.speed, colorIndex: car.colorIndex);
    }
    for (var i = 0; i < _coins.length; i++) {
      final coin = _coins[i];
      _coins[i] = RoadRushCoin(id: coin.id, x: (coin.x - oldRoadLeft) * horizontalScale + roadLeft, y: coin.y * verticalScale, size: coin.size * horizontalScale);
    }
    _clampPlayer();
    if (_traffic.isEmpty && phase == RoadRushPhase.ready) _resetWorld();
  }

  void start() {
    if (phase == RoadRushPhase.ready || phase == RoadRushPhase.paused) phase = RoadRushPhase.playing;
  }
  void pause() { if (phase == RoadRushPhase.playing) { phase = RoadRushPhase.paused; _left = false; _right = false; } }
  void resume() => start();
  void restart() { _resetWorld(); phase = RoadRushPhase.playing; }
  void mainMenu() { _resetWorld(); phase = RoadRushPhase.ready; }
  void crash() { if (phase != RoadRushPhase.playing) return; phase = RoadRushPhase.gameOver; _left = false; _right = false; }

  void setSteering({required bool left, required bool right}) {
    if (phase != RoadRushPhase.playing) { _left = false; _right = false; return; }
    _left = left;
    _right = right;
  }
  void movePlayerBy(double deltaX) {
    if (phase != RoadRushPhase.playing) return;
    _playerX += deltaX;
    _clampPlayer();
  }
  void moveOneLane(int direction) => movePlayerBy(laneWidth * .78 * direction.toDouble());

  void advance(double deltaSeconds) {
    if (phase != RoadRushPhase.playing || !deltaSeconds.isFinite || deltaSeconds <= 0) return;
    final dt = deltaSeconds.clamp(0.0, .05).toDouble();
    elapsedSeconds += dt;
    difficulty = 1 + (distanceMeters ~/ 280);
    scrollSpeed = min(440.0, 180 + distanceMeters * .42).toDouble();
    roadOffset = ((roadOffset + scrollSpeed * dt) % 72.0).toDouble();
    final direction = (_right ? 1 : 0) - (_left ? 1 : 0);
    _playerX += direction.toDouble() * laneWidth * 2.5 * dt;
    _clampPlayer();

    distanceMeters += scrollSpeed * dt / 9;
    _trafficTimer -= dt;
    if (_trafficTimer <= 0) {
      _spawnTrafficIfSafe();
      _trafficTimer = spawnInterval;
    }
    _coinTimer -= dt;
    if (_coinTimer <= 0) {
      _spawnCoinIfSafe();
      _coinTimer = max(1.2, 2.5 - difficulty * .055).toDouble();
    }

    for (var i = _traffic.length - 1; i >= 0; i--) {
      final car = _traffic[i];
      _traffic[i] = car.at(y: car.y + (scrollSpeed + car.speed) * dt);
      if (_traffic[i].y > height + playerHeight) _traffic.removeAt(i);
    }
    for (var i = _coins.length - 1; i >= 0; i--) {
      final coin = _coins[i];
      final moved = RoadRushCoin(id: coin.id, x: coin.x, y: coin.y + scrollSpeed * dt, size: coin.size);
      if (player.bounds.intersects(_coinBounds(moved))) {
        coinsCollected++;
        _coinBursts.add(CoinBurst(x: moved.x + moved.size / 2, y: moved.y + moved.size / 2, remaining: .48));
        _coins.removeAt(i);
      } else if (moved.y > height + moved.size) {
        _coins.removeAt(i);
      } else {
        _coins[i] = moved;
      }
    }
    for (var i = _coinBursts.length - 1; i >= 0; i--) {
      final next = _coinBursts[i].tick(dt);
      if (next.remaining <= 0) { _coinBursts.removeAt(i); } else { _coinBursts[i] = next; }
    }
    score = (distanceMeters * 3).floor() + coinsCollected * 100;
  }

  /// Deterministic hooks used by engine tests and demonstrations.
  void addTrafficForScenario({required int lane, required double y, double extraSpeed = 0}) {
    if (lane < 0 || lane >= laneCount) throw ArgumentError.value(lane, 'lane');
    final carWidth = min(laneWidth * .52, 36.0).toDouble();
    final x = roadLeft + laneWidth * (lane.toDouble() + .5) - carWidth / 2;
    _traffic.add(Vehicle(id: _nextId++, x: x, y: y, width: carWidth, height: carWidth * 1.58, speed: extraSpeed, colorIndex: _nextId % 8));
  }
  void addCoinForScenario({required int lane, required double y}) {
    if (lane < 0 || lane >= laneCount) throw ArgumentError.value(lane, 'lane');
    const coinSize = 18.0;
    _coins.add(RoadRushCoin(id: _nextId++, x: roadLeft + laneWidth * (lane + .5) - coinSize / 2, y: y, size: coinSize));
  }

  Aabb _coinBounds(RoadRushCoin coin) => Aabb(left: coin.x, top: coin.y, width: coin.size, height: coin.size);
  void _spawnTrafficIfSafe() {
    if (_traffic.length >= 18) return;
    final first = _random.nextInt(laneCount);
    for (var offset = 0; offset < laneCount; offset++) {
      final lane = (first + offset) % laneCount;
      final center = roadLeft + laneWidth * (lane.toDouble() + .5);
      final blockedByCar = _traffic.any((car) => (car.bounds.centerX - center).abs() < laneWidth * .35 && car.y < 120);
      final blockedByCoin = _coins.any((coin) => (coin.x + coin.size / 2 - center).abs() < laneWidth * .35 && coin.y < 120);
      if (blockedByCar || blockedByCoin) continue;
      final carWidth = min(laneWidth * .52, 36.0).toDouble();
      _traffic.add(Vehicle(id: _nextId++, x: center - carWidth / 2, y: -carWidth * 1.6, width: carWidth, height: carWidth * 1.58, speed: 18.0 + _random.nextDouble() * 55.0, colorIndex: _random.nextInt(8) + 1));
      return;
    }
  }
  void _spawnCoinIfSafe() {
    if (_coins.length >= 4) return;
    final first = _random.nextInt(laneCount);
    for (var offset = 0; offset < laneCount; offset++) {
      final lane = (first + offset) % laneCount;
      final center = roadLeft + laneWidth * (lane.toDouble() + .5);
      final blocked = _traffic.any((car) => (car.bounds.centerX - center).abs() < laneWidth * .35 && car.y < 170);
      final coinNear = _coins.any((coin) => (coin.x + coin.size / 2 - center).abs() < laneWidth * .35 && coin.y < 170);
      if (blocked || coinNear) continue;
      const coinSize = 18.0;
      _coins.add(RoadRushCoin(id: _nextId++, x: center - coinSize / 2, y: -coinSize, size: coinSize));
      return;
    }
  }
  void _clampPlayer() {
    _playerX = _playerX.clamp(roadLeft, roadLeft + roadWidth - playerWidth).toDouble();
  }
  void _resetWorld() {
    _traffic.clear(); _coins.clear(); _coinBursts.clear();
    score = 0; coinsCollected = 0; distanceMeters = 0; elapsedSeconds = 0;
    difficulty = 1; scrollSpeed = 180; roadOffset = 0; _trafficTimer = .65; _coinTimer = 1.8; _nextId = 1;
    _left = false; _right = false;
    roadWidth = width * .82; roadLeft = (width - roadWidth) / 2; laneWidth = roadWidth / laneCount;
    playerWidth = min(laneWidth * .54, 36.0).toDouble(); playerHeight = playerWidth * 1.58; playerY = height * .76;
    _playerX = width / 2 - playerWidth / 2;
  }
}
