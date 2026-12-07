import '../../algorithms/collision/aabb.dart';

class Vehicle {
  const Vehicle({required this.id, required this.x, required this.y, required this.width, required this.height, required this.speed, required this.colorIndex});
  final int id, colorIndex;
  final double x, y, width, height, speed;
  Aabb get bounds => Aabb(left: x, top: y, width: width, height: height);
  Vehicle at({double? x, double? y}) => Vehicle(id: id, x: x ?? this.x, y: y ?? this.y, width: width, height: height, speed: speed, colorIndex: colorIndex);
}
