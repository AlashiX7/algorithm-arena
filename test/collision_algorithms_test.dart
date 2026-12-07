import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/algorithms/collision/aabb.dart';
import 'package:algorithm_visualizer/algorithms/collision/brute_force.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_pair.dart';
import 'package:algorithm_visualizer/algorithms/collision/spatial_grid.dart';

void main() {
  const brute = BruteForceCollision();
  const grid = SpatialGridCollision();
  Map<int, Aabb> boxes(List<Aabb> values) => {for (var i = 0; i < values.length; i++) i: values[i]};
  Set<CollisionPair> runGrid(Map<int, Aabb> data, [double cell = 32]) => grid.run(data, cellSize: cell).confirmed;

  group('AABB and brute force', () {
    test('empty, singleton, disjoint, overlapping and boundary-touching boxes', () {
      expect(brute.run({}).candidateCount, 0);
      expect(brute.run({0: const Aabb(left: 0, top: 0, width: 10, height: 10)}).candidateCount, 0);
      final separated = boxes([const Aabb(left: 0, top: 0, width: 10, height: 10), const Aabb(left: 11, top: 0, width: 10, height: 10)]);
      expect(brute.run(separated).confirmed, isEmpty);
      final touching = boxes([const Aabb(left: 0, top: 0, width: 10, height: 10), const Aabb(left: 10, top: 0, width: 10, height: 10)]);
      expect(brute.run(touching).confirmed, {CollisionPair(0, 1)});
      expect(const Aabb(left: 0, top: 0, width: 10, height: 10).intersects(const Aabb(left: 9, top: 9, width: 2, height: 2)), isTrue);
    });
    test('brute force generates exactly n choose 2 unique candidates', () {
      final result = brute.run(boxes(List.generate(10, (i) => Aabb(left: i * 50.0, top: 0, width: 8, height: 8))));
      expect(result.candidateCount, 45);
      expect(result.candidates.toSet(), hasLength(45));
      expect(result.aabbTests, 45);
    });
  });
  group('spatial grid correctness', () {
    test('handles multi-cell AABBs without duplicate candidates', () {
      final data = boxes([const Aabb(left: 5, top: 5, width: 90, height: 90), const Aabb(left: 20, top: 20, width: 10, height: 10), const Aabb(left: 130, top: 130, width: 10, height: 10)]);
      final result = grid.run(data, cellSize: 32);
      expect(result.confirmed, {CollisionPair(0, 1)});
      expect(result.candidates, hasLength(1));
      expect(result.occupiedCellCount, greaterThan(1));
    });
    test('same-cell candidates are not falsely counted as collisions', () {
      final data = boxes([const Aabb(left: 1, top: 1, width: 4, height: 4), const Aabb(left: 20, top: 20, width: 4, height: 4)]);
      final result = grid.run(data, cellSize: 32);
      expect(result.candidateCount, 1);
      expect(result.aabbTests, 1);
      expect(result.confirmed, isEmpty);
    });
    test('finds touching-at-cell-boundary objects and ignores different cells', () {
      final data = boxes([const Aabb(left: 0, top: 0, width: 32, height: 20), const Aabb(left: 32, top: 0, width: 10, height: 20), const Aabb(left: 100, top: 100, width: 10, height: 10)]);
      expect(runGrid(data), {CollisionPair(0, 1)});
    });
    test('matches brute force for dense and deterministic randomized data', () {
      final dense = boxes(List.generate(70, (i) => Aabb(left: (i % 9) * 7.0, top: (i % 13) * 6.0, width: 22, height: 25)));
      expect(runGrid(dense, 19), brute.run(dense).confirmed);
      var seed = 71;
      double next() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed % 2000 / 10; }
      final randomish = boxes(List.generate(150, (_) => Aabb(left: next(), top: next(), width: (5 + next() % 80).toDouble(), height: (5 + next() % 90).toDouble())));
      expect(runGrid(randomish, 37), brute.run(randomish).confirmed);
    });
    test('rejects an invalid cell size', () => expect(() => grid.run({}, cellSize: 0), throwsArgumentError));
  });
}
