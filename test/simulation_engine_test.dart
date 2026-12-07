import 'package:flutter_test/flutter_test.dart';
import 'package:algorithm_visualizer/simulation/engine/simulation_engine.dart';

void main() {
  const engine = SimulationEngine();
  test('creates deterministic stable IDs and lane-positioned vehicles', () {
    final first = engine.createVehicles(count: 16, width: 440, height: 580);
    final again = engine.createVehicles(count: 16, width: 440, height: 580);
    expect(first.map((v) => (v.id, v.x, v.y)), again.map((v) => (v.id, v.x, v.y)));
    expect(first.map((v) => v.id).toSet(), hasLength(16));
  });
  test('advances vehicles and wraps them to the road start', () {
    final vehicle = engine.createVehicles(count: 1, width: 440, height: 580).single;
    final advanced = engine.advance([vehicle], deltaSeconds: 1, worldHeight: 580, speedMultiplier: 1).single;
    expect(advanced.y, greaterThan(vehicle.y));
    final wrapped = engine.advance([vehicle.at(y: 570)], deltaSeconds: 1, worldHeight: 580, speedMultiplier: 1).single;
    expect(wrapped.y, -vehicle.height);
  });
  test('empty world dimensions produce no vehicles', () {
    expect(engine.createVehicles(count: 10, width: 0, height: 580), isEmpty);
  });
}
