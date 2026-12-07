# Testing Strategy

- AABB tests cover separated, overlapping, and edge-touching bounds.
- Brute Force tests cover empty/single input and `n(n−1)/2` unique pairs.
- Grid tests cover multi-cell bounds, cell boundaries, duplicate prevention, disjoint cells, and dense inputs.
- Equivalence tests compare confirmed sets for deterministic randomized and dense maps.
- Simulation tests cover deterministic creation, movement, wraparound, and invalid dimensions.
- Benchmark tests cover seeded generation and paired measured result structures.
- Search and sort tests cover empty/singleton, found/missing, duplicates, negative values, sorting copy semantics, and comparison counts.
- Result-data tests cover candidate-pair output, grid occupancy, queried cells, cell footprints, cell size, and vehicle counts for both algorithms.
- Statistics tests cover per-frame counters, the rolling timing window, contact-onset counting, and resets.
- Provider and gameplay tests cover overlay option state, algorithm switching, statistics wiring, crash and restart behavior, and that seeded runs are identical with overlays on or off and with or without a mid-run algorithm switch.
- Widget tests exercise navigation, Road Rush and benchmark interactions, the lab checkboxes and the overlay primitives they draw, keyboard focus after sidebar use, and wide, narrow, and collapsed layouts.

Run `flutter test` in a Flutter-enabled environment. A test should only be described as passing after it has actually run successfully.
