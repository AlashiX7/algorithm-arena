import 'aabb.dart';
import 'brute_force.dart';
import 'collision_result.dart';
import 'spatial_grid.dart';

enum CollisionAlgorithm { bruteForce, spatialGrid, compare }
class CollisionComparison {
  const CollisionComparison({required this.bruteForce, required this.spatialGrid});
  final CollisionResult bruteForce, spatialGrid;
  int get avoidedAabbTests => bruteForce.aabbTests - spatialGrid.aabbTests;
  double get reductionPercent => bruteForce.aabbTests == 0 ? 0 : avoidedAabbTests * 100 / bruteForce.aabbTests;
}
class CollisionEngine {
  const CollisionEngine();
  CollisionComparison compare(Map<int, Aabb> bounds, {required double cellSize}) => CollisionComparison(
    bruteForce: const BruteForceCollision().run(bounds),
    spatialGrid: const SpatialGridCollision().run(bounds, cellSize: cellSize),
  );
}
