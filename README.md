# Algorithm Arena

**Interactive Algorithm Simulation & Performance Analysis**

Algorithm Arena is a local Flutter learning platform centered on Road Rush, a top-down traffic simulation used to compare collision candidate generation with Brute Force and a Spatial Grid. It also includes searching and sorting step visualizers, reproducible benchmarks, and in-app technical documentation.

## Problem statement

Testing every possible pair of moving objects creates `n(n−1)/2` candidate pairs. Spatial partitioning can limit exact collision checks to objects occupying the same cells, but the result depends on object density and grid sizing. The app makes this work visible, measures actual implementations, and verifies that both approaches return the same confirmed AABB collision set.

## Features

- Road Rush: playable endless racing with keyboard, touch, and swipe steering; traffic spawning, coin pickups, score/distance progression, difficulty, pause/restart/game-over states, and a local best score.
- Road Rush Algorithm Lab: a compact sidebar beside the game with a Brute Force / Spatial Grid selector, eight independent overlay checkboxes (bounding boxes, candidate pair lines, spatial grid, occupied cells, queried cells, collision highlights, detection zones, statistics), game controls, a colour legend, and live statistics measured from real gameplay frames. See [docs/algorithm_lab.md](docs/algorithm_lab.md).
- Collision comparison: Brute Force, Spatial Grid, or side-by-side metrics for candidates, AABB tests, confirmed collisions, execution duration, and occupied grid cells.
- Benchmark Lab: seeded sparse, medium, and dense datasets; identical inputs for both algorithms; warm-up plus repeated timings; charts, results table, and CSV clipboard export.
- Algorithm Visualizer: Linear and Binary Search plus Bubble, Selection, Insertion, and Merge Sort with step controls and operation counts.
- Documentation: collision fundamentals, pseudocode, complexity, benchmark method, architecture, testing, references, and AI disclosure.
- Responsive dark interface, CustomPainter scene, Provider state, and fl_chart comparisons. No backend or downloaded assets.

## Technologies and architecture

- Flutter and Dart for the application.
- Provider for focused navigation, simulation, collision, benchmark, search, sort, and playback state.
- shared_preferences stores the Road Rush best score locally on-device.
- A delta-time game engine advances the player, traffic, collectibles, scoring, and difficulty; a Ticker drives frames while pausing safely outside the Playing state.
- CustomPainter renders road markings, cars, and coins; a separate debug renderer draws the Algorithm Lab overlays from the collision result. The painter repaints through listenables, so no widget tree is rebuilt per frame.
- fl_chart renders benchmark results.
- The Road Rush game engine, player steering, traffic spawning, coin pickups, scoring, and difficulty progression live in the simulation layer; `RoadRushGameProvider` controls lifecycle and persists the best score locally.
- Collision and movement engines are plain Dart and do not depend on Flutter widgets.

```text
lib/
  algorithms/       AABB, brute force, spatial grid, statistics collector, search and sorting engines
  benchmarking/     seeded datasets, result models, timing service
  providers/        focused application state (collision, game, visualization options, ...)
  simulation/       vehicle model, Road Rush engine, overlay option model
  screens/          dashboard, Road Rush, benchmark, visualizer, docs, about
  widgets/          shared UI and the Road Rush painter, debug renderer, and lab sidebar
  main.dart         theme, provider setup, responsive navigation, shared UI
test/               algorithm, collision, statistics, simulation, benchmark, provider, and widget tests
docs/               project and technical documentation
```

## Collision detection

Both algorithms are *broad phases* that feed one shared *narrow phase*, the inclusive AABB intersection test. Edge-touching boxes count as intersecting.

- **Brute Force** emits every unique pair of vehicle IDs: `n(n−1)/2` candidates, `Θ(n²)` work.
- **Spatial Grid** inserts each AABB into every uniform cell its bounds overlap (right and bottom edges inclusive), then emits the unique pairs that share a cell. Work is `O(M + Σk² + P)` for `M` object-cell memberships, per-cell occupancy `k`, and `P` unique candidates. Whether it beats Brute Force depends on how vehicles are distributed, the cell size, and the workload; it is not always faster, and grid setup has its own cost.

A **candidate pair** is only a possibility; an **actual collision** is a candidate whose AABBs really intersect. Candidate and AABB-check counts are reported separately from confirmed collisions, and both algorithms must return the same confirmed set. During play the selected algorithm receives the player and traffic bounds on each tick, and a confirmed pair containing the player ends the run. Coin pickup is a separate gameplay overlap, not a traffic collision.

## Road Rush Algorithm Lab

The sidebar controls what is drawn and measured; the full description of each checkbox, each overlay colour, and each statistic is in [docs/algorithm_lab.md](docs/algorithm_lab.md). In brief:

| Checkbox | Shows |
|---|---|
| Bounding Boxes | The exact AABBs given to the algorithm (blue player, green traffic, red when in a confirmed collision) |
| Candidate Pair Lines | A yellow line for every pair the selected algorithm generated |
| Spatial Grid *(grid only)* | The grid in use, at the cell size the algorithm used |
| Occupied Grid Cells *(grid only)* | Orange cells holding at least one vehicle |
| Queried Grid Cells *(grid only)* | Cyan cells shared by 2+ vehicles, where candidate pairs are produced |
| Collision Highlights | Red highlight on vehicles in a confirmed collision |
| Detection Zones *(grid only)* | Dashed block of cells each vehicle is registered in |
| Algorithm Statistics | Shows or hides the live statistics section |

Live statistics (active vehicles, candidate pairs, AABB checks, actual collisions, active grid cells, algorithm execution time) are measured from real frames. Execution time covers candidate generation plus AABB checks only, as a rolling mean. Overlays only read the result the gameplay system already produced; they never recompute collisions or change outcomes, and the algorithm can be switched during play without changing the game state.

## Benchmark methodology

The benchmark generator uses deterministic seeds for sparse, medium, and dense AABB distributions. Both methods process the same immutable dataset. The service warms each method once, runs five repetitions, and reports the mean of the algorithm's own timer (candidate generation plus AABB checks, excluding dataset generation, result wrapping, painting, and movement) together with deterministic operation counts. This is the same interval the live gameplay statistics measure, but benchmark runs are separate, non-animated experiments and their numbers are not gameplay measurements. Timing varies with hardware, runtime, and timer resolution (browser builds are coarse); operation counts are the repeatable quantity. The grid is not always faster.

## Validation

Tests cover AABB boundaries, pair uniqueness, candidate-pair output, grid occupancy, queried cells and cell footprints, dense/randomized equivalence with Brute Force, the statistics collector, algorithm switching, overlay option state, gameplay identical with overlays on or off, crash and restart behavior, vehicle movement and wrapping, reproducible benchmark data, search/sort behavior, and widget tests for the lab checkboxes, overlay visibility, keyboard focus, and responsive layout.

Run locally with:

```shell
flutter pub get
flutter analyze
flutter test
flutter run
```

## Known limitations and future work

- Traffic cars can overlap each other (they have no mutual physics); those traffic-to-traffic overlaps appear as actual collisions in the lab but do not end the run.
- Vehicles use axis-aligned rectangular bounds; rotated vehicles and continuous collision detection are not modeled.
- Traffic follows simple lanes while the player steers horizontally; this is not a realistic traffic physics model.
- Benchmark execution is synchronous for each size/scenario job. Current limits keep workloads bounded; isolates may be useful if larger data sizes are introduced.
- CSV is copied to the local clipboard; the app does not write files or use a backend.
- Potential extensions include configurable road geometry, additional broad-phase structures, and student-selected benchmark seeds.

See [docs/](docs/project_overview.md) for detailed technical notes. Tests are included; execution status must be reported from a Flutter-enabled environment.
