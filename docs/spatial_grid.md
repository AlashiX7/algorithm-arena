# Spatial Grid Candidate Generation

The world uses fixed-size square cells. Each vehicle is inserted into every cell overlapped by its AABB. Pairs within each occupied cell are added to a canonical set, so vehicles spanning multiple cells do not cause duplicate AABB tests.

Let `M` be object-to-cell memberships and `k_c` be the number of members in cell `c`. Work includes `O(M + Σ k_c²)` pair generation and exact tests for the resulting unique pairs. A dense single-cell distribution can approach all-pairs work. Large AABBs increase `M`; small cells can increase memberships, while large cells can increase pair counts.

Correctness does not rely on the grid deciding collision truth. The shared AABB test remains definitive.

## Data exposed for visualization

Besides the confirmed pairs, a Spatial Grid result exposes the cell size, every occupied cell with its members, each vehicle's footprint (the inclusive block of cells it was registered in, which is the region in which it can be paired), and the *queried* cells, i.e. cells shared by two or more vehicles, where pair enumeration produced candidates. A bucket holding a single vehicle is visited but cannot yield a pair, so it is occupied but not queried. Road Rush draws exactly these sets.
