enum RoadRushPhase { ready, playing, paused, gameOver }

class RoadRushCoin {
  const RoadRushCoin({required this.id, required this.x, required this.y, required this.size});
  final int id;
  final double x, y, size;
}

class CoinBurst {
  const CoinBurst({required this.x, required this.y, required this.remaining});
  final double x, y, remaining;
  CoinBurst tick(double delta) => CoinBurst(x: x, y: y, remaining: remaining - delta);
}
