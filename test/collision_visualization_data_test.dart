import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/algorithms/collision/aabb.dart';
import 'package:algorithm_visualizer/algorithms/collision/brute_force.dart';
import 'package:algorithm_visualizer/algorithms/collision/collision_pair.dart';
import 'package:algorithm_visualizer/algorithms/collision/grid_cell.dart';
import 'package:algorithm_visualizer/algorithms/collision/grid_cell_range.dart';
import 'package:algorithm_visualizer/algorithms/collision/spatial_grid.dart';

/// These tests cover the data the Road Rush overlays and statistics consume:
/// candidate pairs, grid occupancy, queried cells, footprints, and counters.
void main() {
  const brute = BruteForceCollision();
  const grid = SpatialGridCollision();
  Map<int, Aabb> boxes(List<Aabb> values) => {for (var i = 0; i < values.length; i++) i: values[i]};
  const a = Aabb(left: 5, top: 5, width: 20, height: 20); // cell (0,0) at size 32
  const b = Aabb(left: 15, top: 15, width: 20, height: 20); // overlaps a, spans cells (0..1, 0..1)
  const c = Aabb(left: 100, top: 100, width: 10, height: 10); // alone in cell (3,3)

  group('Brute Force result data', () {
    test('candidate output is every unique pair and exposes no grid data', () {
      final result = brute.run(boxes([a, b, c]));
      expect(result.candidates.toSet(), {CollisionPair(0, 1), CollisionPair(0, 2), CollisionPair(1, 2)});
      expect(result.candidateCount, 3);
      expect(result.aabbTests, 3);
      expect(result.confirmed, {CollisionPair(0, 1)});
      expect(result.vehicleCount, 3);
      expect(result.usesGrid, isFalse);
      expect(result.cellSize, isNull);
      expect(result.cells, isEmpty);
      expect(result.queriedCells, isEmpty);
      expect(result.footprints, isEmpty);
    });
    test('records a non-negative algorithm time at native resolution', () {
      final result = brute.run(boxes(List.generate(30, (i) => Aabb(left: i * 3.0, top: 0, width: 10, height: 10))));
      expect(result.elapsedMicros, greaterThanOrEqualTo(0));
      expect(result.elapsedMicrosExact, greaterThanOrEqualTo(0));
      expect(result.elapsedMicrosExact, greaterThanOrEqualTo(result.elapsedMicros.toDouble() - 1));
    });
  });

  group('Spatial Grid result data', () {
    test('reports the cell size and vehicle count it actually used', () {
      final result = grid.run(boxes([a, b, c]), cellSize: 32);
      expect(result.cellSize, 32);
      expect(result.usesGrid, isTrue);
      expect(result.vehicleCount, 3);
    });

    test('occupied cells are exactly the cells that contain vehicles', () {
      final result = grid.run(boxes([a, b, c]), cellSize: 32);
      expect(result.cells.keys.toSet(), {
        const GridCell(0, 0), const GridCell(1, 0), const GridCell(0, 1), const GridCell(1, 1), // a (cell 0,0) and b (0..1, 0..1)
        const GridCell(3, 3), // c
      });
      expect(result.cells[const GridCell(0, 0)], [0, 1]);
      expect(result.cells[const GridCell(3, 3)], [2]);
      expect(result.occupiedCellCount, 5);
    });

    test('queried cells are the shared cells where candidate pairs are produced', () {
      final result = grid.run(boxes([a, b, c]), cellSize: 32);
      expect(result.queriedCells, {const GridCell(0, 0)});
      expect(result.queriedCellCount, 1);
      // Every candidate comes from a queried cell, and the lone vehicle never appears in a pair.
      expect(result.candidates, [CollisionPair(0, 1)]);
      expect(result.candidates.any((pair) => pair.lowId == 2 || pair.highId == 2), isFalse);
    });

    test('footprints give each vehicle\'s registered cell block and agree with occupancy', () {
      final data = boxes([a, b, c]);
      final result = grid.run(data, cellSize: 32);
      expect(result.footprints[0], const GridCellRange(minColumn: 0, minRow: 0, maxColumn: 0, maxRow: 0));
      expect(result.footprints[1], const GridCellRange(minColumn: 0, minRow: 0, maxColumn: 1, maxRow: 1));
      expect(result.footprints[2], const GridCellRange(minColumn: 3, minRow: 3, maxColumn: 3, maxRow: 3));
      for (final id in data.keys) {
        final fromCells = {for (final entry in result.cells.entries) if (entry.value.contains(id)) entry.key};
        final footprint = result.footprints[id]!;
        expect(fromCells.length, footprint.cellCount);
        expect(fromCells.every(footprint.contains), isTrue);
      }
    });

    test('candidates are a subset of brute force and confirmed sets are identical', () {
      var seed = 5;
      double next() { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return seed % 3000 / 10; }
      final data = boxes(List.generate(60, (_) => Aabb(left: next(), top: next(), width: 8 + next() % 30, height: 10 + next() % 40)));
      final all = brute.run(data);
      for (final cell in [24.0, 48.0, 64.0, 160.0]) {
        final result = grid.run(data, cellSize: cell);
        expect(result.confirmed, all.confirmed);
        expect(all.candidates.toSet().containsAll(result.candidates), isTrue);
        expect(result.aabbTests, result.candidateCount);
        expect(result.candidateCount, lessThanOrEqualTo(all.candidateCount));
      }
    });

    test('empty input yields empty, well-formed data', () {
      final result = grid.run({}, cellSize: 64);
      expect(result.vehicleCount, 0);
      expect(result.cells, isEmpty);
      expect(result.queriedCells, isEmpty);
      expect(result.candidates, isEmpty);
    });
  });
}
