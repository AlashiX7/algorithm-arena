# Collision Detection

## AABB

An axis-aligned bounding box is represented by left, top, width, and height. Its right and bottom edges are derived. Two boxes intersect when their projections overlap on both axes using inclusive comparisons; edge contact therefore counts as intersection.

## Broad and exact phases

Brute Force or Spatial Grid creates candidate pairs (broad phase). Each candidate is then passed to the shared AABB predicate. Candidate counts, AABB tests, and confirmed collisions are distinct metrics.

## Correctness

Grid insertion includes each cell touched by the AABB bounds, including a boundary cell when an edge lies on a cell boundary. Unique canonical ID pairs are deduplicated before AABB testing. Brute Force serves as the reference set for equivalence tests.

## Candidate pairs versus actual collisions

A candidate pair is a pair the broad phase proposes; an actual collision is a candidate whose AABBs intersect. Road Rush shows them differently (yellow lines versus red highlights) and counts them separately (Candidate Pairs / AABB Checks versus Actual Collisions). See [algorithm_lab.md](algorithm_lab.md).
