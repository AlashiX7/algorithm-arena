import 'aabb.dart';
import 'collision_pair.dart';
import 'collision_result.dart';
import 'grid_cell.dart';
import 'grid_cell_range.dart';

/// Inserts each AABB into every overlapped uniform cell. Candidate pairs are
/// deduplicated before the same AABB test used by brute force is applied.
class SpatialGridCollision {
  const SpatialGridCollision();
  CollisionResult run(Map<int, Aabb> bounds, {required double cellSize}) {
    if (cellSize <= 0 || !cellSize.isFinite) throw ArgumentError.value(cellSize, 'cellSize', 'Must be a finite positive value.');
    final watch = Stopwatch()..start();
    final cells = <GridCell, List<int>>{};
    final footprints = <int, GridCellRange>{};
    final ids = bounds.keys.toList();
    for (final id in ids) {
      final box = bounds[id]!;
      final minColumn = (box.left / cellSize).floor();
      // Inclusive max cells preserve pairs whose AABBs touch exactly at a
      // cell boundary; AABB intersection remains the source of truth.
      final maxColumn = (box.right / cellSize).floor();
      final minRow = (box.top / cellSize).floor();
      final maxRow = (box.bottom / cellSize).floor();
      footprints[id] = GridCellRange(minColumn: minColumn, minRow: minRow, maxColumn: maxColumn, maxRow: maxRow);
      for (var row = minRow; row <= maxRow; row++) {
        for (var column = minColumn; column <= maxColumn; column++) {
          (cells[GridCell(column, row)] ??= <int>[]).add(id);
        }
      }
    }
    final candidates = <CollisionPair>{};
    final queriedCells = <GridCell>{};
    for (final entry in cells.entries) {
      final members = entry.value;
      // A bucket with a single occupant cannot yield a pair. Cells that are
      // shared by 2+ AABBs are the ones whose pairs are enumerated below.
      if (members.length > 1) queriedCells.add(entry.key);
      for (var i = 0; i < members.length; i++) {
        for (var j = i + 1; j < members.length; j++) {
          candidates.add(CollisionPair(members[i], members[j]));
        }
      }
    }
    final ordered = candidates.toList();
    final confirmed = <CollisionPair>{};
    for (final pair in ordered) {
      if (bounds[pair.lowId]!.intersects(bounds[pair.highId]!)) confirmed.add(pair);
    }
    watch.stop();
    return CollisionResult(
      candidates: ordered,
      confirmed: confirmed,
      aabbTests: ordered.length,
      elapsedMicros: watch.elapsedMicroseconds,
      elapsedMicrosExact: watch.elapsedTicks * 1000000 / watch.frequency,
      vehicleCount: ids.length,
      cellSize: cellSize,
      cells: cells.map((cell, members) => MapEntry(cell, List.unmodifiable(members))),
      queriedCells: queriedCells,
      footprints: footprints,
    );
  }
}
