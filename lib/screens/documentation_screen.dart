import 'package:flutter/material.dart';
import '../widgets/common/arena_components.dart';

class DocumentationScreen extends StatelessWidget {
  const DocumentationScreen({super.key});
  @override
  Widget build(BuildContext context) => ArenaPage(title: 'Documentation', subtitle: 'Technical reference for the simulation, collision engines, experiment method, and application architecture.', child: Column(children: const [
    _DocSection(title: 'A · Project overview', icon: Icons.flag_outlined, expanded: true, children: [
      _DocText('Purpose: make algorithm work observable and measurable with an interactive vehicle scene. The project asks how spatial partitioning changes the number of collision candidates compared with checking every pair.'),
      _DocText('Problem statement: for N moving objects, a naïve collision broad phase compares every unique pair. The resulting N(N−1)/2 candidate count grows quadratically. A uniform spatial grid can reduce checks when objects occupy separate cells, while exact AABB testing preserves correctness.'),
      _DocText('Scope: deterministic lane traffic, player steering, coins, score and distance progression, axis-aligned vehicle bounds, brute-force and uniform-grid candidate generation, reproducible benchmarks, searching and sorting demonstrations. Realistic physics, rotation, and network services are outside scope.'),
    ]),
    _DocSection(title: 'Road Rush gameplay and controls', icon: Icons.sports_esports_outlined, children: [
      _DocText('Road Rush is a playable endless racer with Ready, Playing, Paused, and Game Over states. A Ticker supplies elapsed time to a bounded-delta game engine. Lane markings, traffic, and coins move down the viewport while the player car steers horizontally near the lower edge.'),
      _DocText('Desktop controls: Left/Right Arrow or A/D steer; Space pauses or resumes. Touch controls provide left/right hold and tap actions, and horizontal swipes steer directly. Traffic spawns only in lanes with a safe entrance gap; a full entrance delays the spawn. Traffic and coins are removed after leaving the world bounds.'),
      _DocText('Score grows with distance and collected coins. Traffic arrival interval decreases with difficulty. The selected Brute Force or Spatial Grid broad phase runs each gameplay tick on the player and traffic AABBs; the shared inclusive AABB test confirms contact before Game Over. Coins use a separate pickup overlap and are not counted as traffic collisions.'),
      _DocText('Best score is stored locally through shared_preferences. Game pause stops movement and spawning. Restart clears the current score, distance, coins, and traffic; the best score remains.'),
      _DocText('Algorithm Lab: the sidebar beside the game selects the collision algorithm and toggles eight independent overlays: Bounding Boxes (the exact AABBs given to the algorithm; participants of a confirmed collision turn red), Candidate Pair Lines (pairs the selected algorithm generated), Spatial Grid, Occupied Cells (cells holding a vehicle), Queried Cells (cells shared by two or more vehicles, where pairs are produced), Collision Highlights (confirmed AABB intersections), Detection Zones (the block of cells each vehicle is registered in), and Algorithm Statistics. Grid overlays apply to the Spatial Grid only. Overlays read the collision result already produced for the frame; they never change collision outcomes.'),
      _DocText('Live statistics are measured from gameplay frames: active vehicles, candidate pairs, AABB checks, actual collisions (current frame, with a session total of contact onsets), occupied grid cells, and algorithm execution time (candidate generation plus AABB checks, averaged over a rolling window). They are separate from Benchmark Lab measurements.'),
    ]),
    _DocSection(title: 'B · Collision detection fundamentals', icon: Icons.crop_square, children: [
      _DocText('Collision detection identifies pairs of objects that overlap. A broad phase cheaply filters possible pairs; a narrow phase applies an exact shape test. This project uses AABB intersection as its exact test for rectangular vehicle proxies.'),
      _DocCode('AABB A = [left, right] × [top, bottom]\nintersects(A, B) =\n  A.left ≤ B.right AND A.right ≥ B.left AND\n  A.top ≤ B.bottom AND A.bottom ≥ B.top'),
      _DocText('The comparisons are inclusive, so boxes that touch at an edge count as intersecting. Candidate pairs are not collisions by themselves: every candidate is separately tested and only intersecting boxes enter the confirmed set.'),
    ]),
    _DocSection(title: 'C · Brute Force', icon: Icons.all_inclusive, children: [
      _DocText('Sort stable vehicle IDs, visit each index pair once, and run the shared AABB intersection test. This generates all possible unique pairs, including pairs that are far apart.'),
      _DocCode('for i = 0 .. N-1:\n  for j = i+1 .. N-1:\n    candidates.add((id[i], id[j]))\n    aabbTests += 1\n    if intersects(bounds[i], bounds[j]):\n      confirmed.add(pair)'),
      _DocComplexity('Candidate generation and tests: Θ(N²). Auxiliary space: Θ(N²) to retain candidate pairs. Advantages: simple, complete, and a useful reference implementation. Best for small object counts or correctness comparisons; expensive as N grows.'),
    ]),
    _DocSection(title: 'D · Spatial Grid', icon: Icons.grid_on, children: [
      _DocText('The world is divided into equal square cells. Each AABB is inserted into every cell touched by its bounds. Every pair within a shared cell becomes a candidate; a set removes duplicates caused by objects spanning multiple cells. The same AABB function confirms collisions.'),
      _DocCode('for each vehicle v:\n  for each cell overlapped by bounds(v):\n    grid[cell].add(v.id)\nfor each cell with members:\n  add each unique pair to candidateSet\nfor each pair in candidateSet:\n  if intersects(bounds[a], bounds[b]): confirm(pair)'),
      _DocComplexity('Let M be total object-to-cell memberships and P the unique pairs sharing cells. Work is O(M + sum over cells of k² + P), plus AABB tests. In dense or poorly sized grids, P can approach N(N−1)/2. Large bounds may occupy many cells. Cell size trades memory and membership work against candidate density.'),
      _DocText('The right and bottom cell coordinates are inclusive to keep edge-touching AABBs from being missed at grid boundaries. Stable IDs make pair de-duplication independent of iteration order.'),
    ]),
    _DocSection(title: 'E · Algorithm comparison', icon: Icons.compare_arrows, children: [
      _CompareTable(),
      _DocText('Brute Force has predictable quadratic candidate generation regardless of distribution. Grid candidate counts depend on cell size, object size, and density. A sparse arrangement can reduce exact tests; a dense arrangement can erase the benefit. Grid setup itself has a cost.'),
    ]),
    _DocSection(title: 'F · Benchmark methodology', icon: Icons.speed, children: [
      _DocText('A seeded dataset generator creates AABBs for sparse, medium, and dense distributions. For each chosen vehicle count, both algorithms receive the same immutable map of IDs to bounds. The generator seed depends on the scenario and input size, so repeated experiments are reproducible.'),
      _DocText('The benchmark performs one warm-up, then measures five executions with Stopwatch and reports the mean elapsed microseconds. Dataset generation, simulation movement, widget building, and painting happen outside the timed block. Candidate pairs, AABB tests, confirmed collisions, and occupied cells are reported separately from time.'),
      _DocText('Microbenchmarks are sensitive to device, runtime compilation, thermal state, and timer resolution. Small elapsed times may be noisy. Operation counts are deterministic for a fixed dataset and grid size; timing is not. The benchmark verifies that the confirmed collision sets agree.'),
    ]),
    _DocSection(title: 'G · Searching and sorting', icon: Icons.sort, children: [
      _DocText('Linear Search checks values from the beginning and returns the first matching index. Best O(1), average/worst O(n) time; O(1) extra space.'),
      _DocCode('for i = 0 .. n-1:\n  if values[i] == target: return i\nreturn -1'),
      _DocText('Binary Search repeatedly halves an ascending sorted range. Best O(1), average/worst O(log n) time and O(1) extra space in its iterative implementation. Input order is validated; it is never sorted silently.'),
      _DocCode('low = 0; high = n-1\nwhile low <= high:\n  mid = low + (high-low) div 2\n  if a[mid] == target: return mid\n  if a[mid] < target: low = mid+1\n  else: high = mid-1'),
      _DocText('Bubble Sort: O(n) best with early exit, O(n²) average/worst, O(1) extra space. Selection Sort: O(n²) in all cases, O(1) extra space. Insertion Sort: O(n) best and O(n²) average/worst, O(1) extra space. Merge Sort: O(n log n) in all cases, O(n) auxiliary space. Implementations return copies and record educational comparison/operation steps.'),
    ]),
    _DocSection(title: 'H · Application architecture and data flow', icon: Icons.layers_outlined, children: [
      _DocText('The algorithm layer contains plain Dart models and deterministic engines. SimulationEngine creates and advances Vehicle data. Providers own user-facing state and call those engines. Screens render provider state; RoadRushPainter draws already-computed vehicle and collision data and contains no algorithm logic.'),
      _DocCode('UI controls → focused Provider → engine/service\n                       ↓\n             immutable result models\n                       ↓\n         painter, metrics, charts, tables'),
      _DocText('Key folders: algorithms/collision, algorithms/searching, algorithms/sorting, simulation/engine, simulation/models, benchmarking/generators, benchmarking/services, providers, screens. Flutter dependencies stay outside collision and movement engines.'),
    ]),
    _DocSection(title: 'I · Testing strategy', icon: Icons.fact_check_outlined, children: [
      _DocText('Pure algorithm tests cover empty/single inputs, intersecting and separated bounds, exact boundary contact, multi-cell insertion, duplicate prevention, invalid cell sizes, dense cases, and deterministic data compared against brute force. Simulation engine tests cover reproducible creation, movement, wrapping, and invalid dimensions. Benchmark tests cover seeded data, paired measurements, and result structure.'),
      _DocText('Search/sort tests cover algorithm edge cases and deterministic comparisons. Widget tests should exercise navigation, Road Rush control actions, algorithm selection, and benchmark completion, rather than only checking labels. Run the full suite with flutter test on a Flutter-enabled SDK.'),
    ]),
    _DocSection(title: 'J · References and AI usage', icon: Icons.menu_book_outlined, children: [
      _DocText('Suggested references to verify against the course citation style: Christer Ericson, Real-Time Collision Detection (Morgan Kaufmann, 2004); Thomas H. Cormen, Charles E. Leiserson, Ronald L. Rivest, and Clifford Stein, Introduction to Algorithms, 4th ed. (MIT Press, 2022); official Flutter documentation and Dart language documentation. No page-specific quotations or experimental claims are attributed here.'),
      _DocText('AI usage disclosure: AI assistance was used to draft application scaffolding, algorithm explanations, UI composition, and test cases. The collision logic, complexity claims, test outcomes, and final implementation must be reviewed and verified by the student team before submission or viva. AI output is not a substitute for project-specific measurements or course-approved citations.'),
    ]),
  ]));
}

class _DocSection extends StatelessWidget {
  const _DocSection({required this.title, required this.icon, required this.children, this.expanded = false});
  final String title; final IconData icon; final List<Widget> children; final bool expanded;
  @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(bottom: 8), child: ArenaCard(padding: EdgeInsets.zero, child: Material(color: arenaSurface, borderRadius: BorderRadius.circular(14), clipBehavior: Clip.antiAlias, child: ExpansionTile(leading: Icon(icon, color: arenaBlue), title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)), initiallyExpanded: expanded, childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16), children: children))));
}
class _DocText extends StatelessWidget { const _DocText(this.text); final String text; @override Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 9), child: Align(alignment: Alignment.centerLeft, child: Text(text, style: const TextStyle(color: Color(0xffc0cbe0), height: 1.55)))); }
class _DocCode extends StatelessWidget { const _DocCode(this.text); final String text; @override Widget build(BuildContext context) => Container(width: double.infinity, margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: arenaBackground, borderRadius: BorderRadius.circular(8)), child: SelectableText(text, style: const TextStyle(color: arenaBlue, fontFamily: 'monospace', fontSize: 12, height: 1.5))); }
class _DocComplexity extends StatelessWidget { const _DocComplexity(this.text); final String text; @override Widget build(BuildContext context) => _DocText(text); }

class _CompareTable extends StatelessWidget {
  const _CompareTable();
  @override Widget build(BuildContext context) => SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(columns: const [DataColumn(label: Text('Property')), DataColumn(label: Text('Brute Force')), DataColumn(label: Text('Spatial Grid'))], rows: const [
    DataRow(cells: [DataCell(Text('Candidates')), DataCell(Text('All unique pairs')), DataCell(Text('Shared-cell pairs'))]),
    DataRow(cells: [DataCell(Text('Worst-case work')), DataCell(Text('Θ(n²)')), DataCell(Text('Can approach Θ(n²)'))]),
    DataRow(cells: [DataCell(Text('Extra structure')), DataCell(Text('None')), DataCell(Text('Cell membership map'))]),
    DataRow(cells: [DataCell(Text('Sensitive to distribution')), DataCell(Text('No')), DataCell(Text('Yes'))]),
  ]));
}
