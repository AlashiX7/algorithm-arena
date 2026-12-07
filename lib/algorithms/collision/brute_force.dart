import 'aabb.dart';
import 'collision_pair.dart';
import 'collision_result.dart';

/// Generates all unique pairs, then tests every generated pair with AABB.
class BruteForceCollision {
  const BruteForceCollision();
  CollisionResult run(Map<int, Aabb> bounds) {
    final watch = Stopwatch()..start();
    // Vehicle maps are built in stable ID order by the simulation and dataset
    // generator; pair IDs themselves are canonicalized by CollisionPair.
    final ids = bounds.keys.toList();
    final candidates = <CollisionPair>[];
    final confirmed = <CollisionPair>{};
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final pair = CollisionPair(ids[i], ids[j]);
        candidates.add(pair);
        if (bounds[pair.lowId]!.intersects(bounds[pair.highId]!)) confirmed.add(pair);
      }
    }
    watch.stop();
    return CollisionResult(
      candidates: candidates,
      confirmed: confirmed,
      aabbTests: candidates.length,
      elapsedMicros: watch.elapsedMicroseconds,
      elapsedMicrosExact: watch.elapsedTicks * 1000000 / watch.frequency,
      vehicleCount: ids.length,
    );
  }
}
