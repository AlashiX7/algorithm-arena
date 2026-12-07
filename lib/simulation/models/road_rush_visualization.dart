import '../../algorithms/collision/collision_engine.dart';

/// The independent overlays of the Road Rush Algorithm Lab.
enum VisualizationOption {
  boundingBoxes('Show Bounding Boxes', 'Exact AABBs fed to the collision test', false),
  candidatePairLines('Show Candidate Pair Lines', 'Pairs produced by candidate generation', false),
  spatialGrid('Show Spatial Grid', 'The grid the algorithm is using', true),
  occupiedCells('Show Occupied Grid Cells', 'Cells holding at least one vehicle', true),
  queriedCells('Show Queried Grid Cells', 'Cells shared by 2+ vehicles (pairs made here)', true),
  collisionHighlights('Show Collision Highlights', 'Vehicles whose AABBs actually intersect', false),
  detectionZones('Show Detection Zones', 'Cell block each vehicle is registered in', true),
  statistics('Show Algorithm Statistics', 'Live measured values from gameplay', false);

  const VisualizationOption(this.label, this.description, this.requiresSpatialGrid);
  final String label, description;

  /// True when the overlay only has meaning for the Spatial Grid algorithm.
  final bool requiresSpatialGrid;
}

/// User's overlay choices. Pure state: it never influences collision results.
class RoadRushVisualizationSettings {
  RoadRushVisualizationSettings({Iterable<VisualizationOption>? enabled})
      : _enabled = {...(enabled ?? defaults)};

  static const defaults = {VisualizationOption.boundingBoxes, VisualizationOption.collisionHighlights, VisualizationOption.statistics};

  final Set<VisualizationOption> _enabled;

  /// The checkbox state, which is preserved even while an option is unavailable.
  bool isEnabled(VisualizationOption option) => _enabled.contains(option);

  /// Whether the option can do anything for [algorithm].
  bool isAvailable(VisualizationOption option, CollisionAlgorithm algorithm) =>
      !option.requiresSpatialGrid || algorithm == CollisionAlgorithm.spatialGrid;

  /// Whether the overlay should actually be drawn right now.
  bool isVisible(VisualizationOption option, CollisionAlgorithm algorithm) => isEnabled(option) && isAvailable(option, algorithm);

  /// Returns true when the state changed.
  bool set(VisualizationOption option, bool value) => value ? _enabled.add(option) : _enabled.remove(option);

  bool get anyEnabled => _enabled.isNotEmpty;
}
