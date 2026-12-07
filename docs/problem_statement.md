# Problem Statement

For `n` vehicles, the all-pairs method considers `n(n−1)/2` unique pairs each update. This is simple and complete but may spend work on distant vehicles. A uniform spatial grid organizes object bounds by location and generates candidates from shared cells. Its usefulness depends on spatial distribution, object dimensions, and cell size.

This project simulates vehicles and compares the candidate-generation costs while applying the same AABB intersection predicate to each generated candidate. Correctness requires the confirmed collision sets to agree for identical bounds.

## Objectives and non-goals

The implementation emphasizes deterministic inputs, visible intermediate work, measurable operation counts, and repeatable experiments. It is an educational simulation, not a physics engine or production traffic system.
