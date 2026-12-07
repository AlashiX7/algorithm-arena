/// Axis-aligned rectangle used by the collision algorithms. Coordinates are
/// world-space logical units; touching edges count as an intersection.
class Aabb {
  const Aabb({required this.left, required this.top, required this.width, required this.height});
  final double left, top, width, height;
  double get right => left + width;
  double get bottom => top + height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  bool intersects(Aabb other) =>
      left <= other.right && right >= other.left &&
      top <= other.bottom && bottom >= other.top;
}
