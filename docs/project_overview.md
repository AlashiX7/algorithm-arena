# Project Overview

Algorithm Arena demonstrates algorithm behavior rather than presenting performance claims in advance. Road Rush animates deterministic vehicles and separates collision broad-phase candidates from exact AABB confirmations.

## Objectives

- Make candidate generation and collision testing separately observable.
- Compare Brute Force and Spatial Grid on exactly the same positions.
- Collect real elapsed-time and operation-count measurements.
- Retain introductory searching and sorting demonstrations.
- Keep algorithm logic independent of Flutter UI code.

## Scope

The simulation uses lane-based movement and axis-aligned rectangles. It does not model rotation, realistic traffic rules, or continuous collision detection. See [collision_detection.md](collision_detection.md) and [benchmarking_methodology.md](benchmarking_methodology.md).
