# System Architecture

## Layers

- `algorithms/`: plain Dart collision, searching, and sorting engines plus result models.
- `simulation/`: vehicle data and deterministic movement.
- `simulation/engine/road_rush_game_engine.dart`: frame-rate independent game lifecycle, steering, traffic, coins, distance, score, and difficulty.
- `benchmarking/`: seeded AABB dataset generation, typed measurement results, repeated timing service.
- `providers/`: navigation, simulation, collision, benchmark, Road Rush lifecycle/best-score persistence, search, sort, and playback state.
- `screens/`: dashboard, Road Rush, benchmark, visualizer, documentation, and about.

## Data flow

Controls update a focused Provider. Providers call an engine or service and expose immutable result data. The Road Rush painter only renders vehicles and collision results; it does not generate pairs or perform collision tests. Benchmark charts and tables consume the same stored benchmark result objects.

## Simulation rendering

Road Rush uses a Flutter ticker for bounded time-step movement and stops spawning and movement outside the Playing state. Every gameplay tick advances entities, builds player/traffic AABBs, runs the selected broad phase, applies the shared AABB predicate, and ends the run on player contact. The painter only renders already-computed game and collision state. The ticker is stopped and disposed with the screen.

## Algorithm Lab data flow

`CollisionProvider.update` runs the selected algorithm once per tick and stores the `CollisionResult`, the exact `Map<int, Aabb>` it was given, and feeds a `CollisionStatisticsCollector`. `RoadRushVisualizationProvider` holds only the overlay checkbox state. One persistent `RoadRushGamePainter` reads the engine, the collision provider, and the visualization provider at paint time and repaints through a merged listenable; `RoadRushDebugRenderer` draws the overlays from the stored result. `RoadRushLabPanel` renders the sidebar and forwards user intent to the screen, which owns the single game `Ticker`. Statistics reach the sidebar through a throttled `ValueListenable`.
