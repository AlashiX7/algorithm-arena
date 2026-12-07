import 'grid_cell.dart';

/// Inclusive rectangular block of grid cells covered by one AABB.
///
/// This is the exact set of cells the Spatial Grid registers a vehicle in, so
/// it is also the region in which that vehicle can be paired with others.
class GridCellRange {
  const GridCellRange({required this.minColumn, required this.minRow, required this.maxColumn, required this.maxRow});
  final int minColumn, minRow, maxColumn, maxRow;

  int get columnCount => maxColumn - minColumn + 1;
  int get rowCount => maxRow - minRow + 1;
  int get cellCount => columnCount * rowCount;
  bool contains(GridCell cell) => cell.column >= minColumn && cell.column <= maxColumn && cell.row >= minRow && cell.row <= maxRow;

  @override
  bool operator ==(Object other) =>
      other is GridCellRange && minColumn == other.minColumn && minRow == other.minRow && maxColumn == other.maxColumn && maxRow == other.maxRow;
  @override
  int get hashCode => Object.hash(minColumn, minRow, maxColumn, maxRow);
  @override
  String toString() => 'GridCellRange(cols $minColumn..$maxColumn, rows $minRow..$maxRow)';
}
