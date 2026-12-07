import 'package:flutter/foundation.dart';
import '../simulation/engine/simulation_engine.dart';
import '../simulation/models/vehicle.dart';

class SimulationProvider extends ChangeNotifier {
  SimulationProvider() { reset(); }
  final SimulationEngine _engine = const SimulationEngine();
  List<Vehicle> _vehicles = const [];
  List<Vehicle> get vehicles => _vehicles;
  double worldWidth = 440, worldHeight = 580, speed = 1;
  int requestedCount = 20;
  bool running = false, debugOverlay = false;
  int _nextId = 0;
  static const maxVehicles = 120;

  void setWorldSize(double width, double height) {
    if (width <= 0 || height <= 0 || (width - worldWidth).abs() < 1 && (height - worldHeight).abs() < 1) return;
    worldWidth = width; worldHeight = height;
    reset(keepRunning: running);
  }
  void setVehicleCount(int count) {
    final next = count.clamp(1, maxVehicles).toInt();
    if (next == requestedCount) return;
    requestedCount = next;
    reset(keepRunning: running);
  }
  void addVehicle() => setVehicleCount(requestedCount + 1);
  void removeVehicle() => setVehicleCount(requestedCount - 1);
  void setSpeed(double value) { speed = value.clamp(.5, 3).toDouble(); notifyListeners(); }
  void toggleDebug() { debugOverlay = !debugOverlay; notifyListeners(); }
  void start() { if (running) return; running = true; notifyListeners(); }
  void pause({bool notify = true}) { if (!running) return; running = false; if (notify) notifyListeners(); }
  void toggleRun() => running ? pause() : start();
  void reset({bool keepRunning = false}) {
    running = keepRunning;
    _vehicles = _engine.createVehicles(count: requestedCount, width: worldWidth, height: worldHeight);
    _nextId = requestedCount;
    notifyListeners();
  }
  void advance(double dt) {
    if (!running) return;
    _vehicles = _engine.advance(_vehicles, deltaSeconds: dt.clamp(0, .05).toDouble(), worldHeight: worldHeight, speedMultiplier: speed);
    notifyListeners();
  }
  void addOne() {
    if (requestedCount >= maxVehicles) return;
    requestedCount++;
    final generated = _engine.createVehicles(count: requestedCount, width: worldWidth, height: worldHeight).last;
    _vehicles = List.unmodifiable([..._vehicles, Vehicle(id: _nextId++, x: generated.x, y: -generated.height, width: generated.width, height: generated.height, speed: generated.speed, colorIndex: generated.colorIndex)]);
    notifyListeners();
  }
  void removeOne() {
    if (requestedCount <= 1) return;
    requestedCount--;
    _vehicles = List.unmodifiable(_vehicles.take(requestedCount));
    notifyListeners();
  }
}
