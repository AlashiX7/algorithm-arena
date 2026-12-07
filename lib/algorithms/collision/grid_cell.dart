class GridCell implements Comparable<GridCell> {
  const GridCell(this.column, this.row);
  final int column, row;
  @override
  bool operator ==(Object other) => other is GridCell && column == other.column && row == other.row;
  @override
  int get hashCode => Object.hash(column, row);
  @override
  int compareTo(GridCell other) => row != other.row ? row.compareTo(other.row) : column.compareTo(other.column);
}
