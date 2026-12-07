import 'collision_pair.dart';
import 'grid_cell.dart';
import 'grid_cell_range.dart';

/// Output of one broad-phase + AABB pass. Everything the Road Rush overlays and
/// statistics display is read from this object; nothing is recomputed for
/// visualization.
class CollisionResult {
  CollisionResult({
    required List<CollisionPair> candidates,
    required Set<CollisionPair> confirmed,
    required this.aabbTests,
    required this.elapsedMicros,
    double? elapsedMicrosExact,
    this.vehicleCount = 0,
    this.cellSize,
    Map<GridCell, List<int>> cells = const {},
    Set<GridCell> queriedCells = const {},
    Map<int, GridCellRange> footprints = const {},
  })  : candidates = List.unmodifiable(candidates),
        confirmed = Set.unmodifiable(confirmed),
        elapsedMicrosExact = elapsedMicrosExact ?? elapsedMicros.toDouble(),
        cells = Map.unmodifiable(cells),
        queriedCells = Set.unmodifiable(queriedCells),
        footprints = Map.unmodifiable(footprints);

  /// Pairs produced by candidate generation, each of which received one AABB test.
  final List<CollisionPair> candidates;

  /// Candidates whose AABBs actually intersect.
  final Set<CollisionPair> confirmed;
  final int aabbTests;

  /// Whole microseconds spent inside the algorithm (candidate generation plus
  /// AABB tests). Result wrapping, painting, and game logic are excluded.
  final int elapsedMicros;

  /// The same interval at the timer's native resolution, for averaging.
  final double elapsedMicrosExact;

  /// Number of AABBs the algorithm was given.
  final int vehicleCount;

  /// Grid cell edge length used for this result; null for Brute Force.
  final double? cellSize;

  /// Spatial Grid only: every cell holding at least one AABB, with its members.
  final Map<GridCell, List<int>> cells;

  /// Spatial Grid only: cells shared by two or more AABBs. These are the
  /// buckets in which pair enumeration actually produced candidates.
  final Set<GridCell> queriedCells;

  /// Spatial Grid only: the block of cells each AABB was registered in.
  final Map<int, GridCellRange> footprints;

  /// Retained name from the earlier API; identical to [queriedCells].
  Set<GridCell> get activeCells => queriedCells;

  int get candidateCount => candidates.length;
  int get collisionCount => confirmed.length;
  int get occupiedCellCount => cells.length;
  int get queriedCellCount => queriedCells.length;
  bool get usesGrid => cellSize != null;
}
