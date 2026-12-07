/// Canonically ordered pair, so pair equality is independent of argument order.
class CollisionPair implements Comparable<CollisionPair> {
  CollisionPair(int first, int second)
      : assert(first != second),
        lowId = first < second ? first : second,
        highId = first < second ? second : first;
  final int lowId, highId;
  @override
  bool operator ==(Object other) => other is CollisionPair && lowId == other.lowId && highId == other.highId;
  @override
  int get hashCode => Object.hash(lowId, highId);
  @override
  int compareTo(CollisionPair other) => lowId != other.lowId ? lowId.compareTo(other.lowId) : highId.compareTo(other.highId);
  @override
  String toString() => '($lowId, $highId)';
}
