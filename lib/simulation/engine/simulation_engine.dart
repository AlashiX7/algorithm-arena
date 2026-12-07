import '../models/vehicle.dart';

/// Deterministic lane-based traffic state. Y increases down the road and
/// vehicles wrap to the start when they leave the viewport.
class SimulationEngine {
  const SimulationEngine({this.laneCount = 4, this.vehicleWidth = 20, this.vehicleHeight = 36});
  final int laneCount;
  final double vehicleWidth, vehicleHeight;

  List<Vehicle> createVehicles({required int count, required double width, required double height}) {
    if (count < 0) throw ArgumentError.value(count, 'count');
    if (width <= 0 || height <= 0) return const [];
    final roadWidth = width * .72;
    final leftEdge = (width - roadWidth) / 2;
    final laneWidth = roadWidth / laneCount;
    final perLane = (count / laneCount).ceil().clamp(1, count == 0 ? 1 : count);
    final rowSpacing = height / perLane;
    return List.unmodifiable(List.generate(count, (id) {
      final lane = id % laneCount;
      final row = id ~/ laneCount;
      final centerX = leftEdge + laneWidth * (lane.toDouble() + .5);
      return Vehicle(id: id, x: (centerX - vehicleWidth / 2).toDouble(), y: (row.toDouble() * rowSpacing + 10.0).toDouble(), width: vehicleWidth, height: vehicleHeight, speed: (42.0 + (id % 5) * 5.0).toDouble(), colorIndex: id % 8);
    }));
  }

  List<Vehicle> advance(List<Vehicle> vehicles, {required double deltaSeconds, required double worldHeight, required double speedMultiplier}) {
    if (!deltaSeconds.isFinite || deltaSeconds < 0) throw ArgumentError.value(deltaSeconds, 'deltaSeconds');
    if (worldHeight <= 0) return vehicles;
    return List.unmodifiable(vehicles.map((vehicle) {
      final nextY = vehicle.y + vehicle.speed * speedMultiplier * deltaSeconds;
      return vehicle.at(y: nextY >= worldHeight ? -vehicle.height : nextY);
    }));
  }
}
