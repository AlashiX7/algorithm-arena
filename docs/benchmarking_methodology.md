# Benchmarking Methodology

The in-memory generator creates reproducible sparse, medium, and dense maps of integer IDs to AABBs. Its seed is derived from dataset size and scenario. Both algorithms receive the same immutable dataset.

The service performs one warm-up then runs five repetitions per algorithm and averages the algorithm's own `Stopwatch` interval, which covers candidate generation plus AABB tests and excludes building the result object. The Spatial Grid cell size is configurable and is held constant across the run. The service excludes dataset generation, vehicle animation, widget layout, and painting. It reports average elapsed microseconds plus candidate count, AABB tests, confirmed collisions, and occupied cells. The confirmed sets are checked for equivalence before results are returned.

Wall-clock timings vary across devices, runtime compilation, load, and timer granularity. Operation counts are more repeatable for fixed input and configuration. A Spatial Grid may be less useful for dense distributions or a poor cell size.

Benchmark measurements are independent of live gameplay statistics: they use their own seeded, non-animated datasets and are never mixed with Road Rush frame timings, although both measure the same algorithm interval. No benchmark outcome is assumed in advance; Spatial Grid is not always faster, and its result depends on distribution, cell size, and workload.
