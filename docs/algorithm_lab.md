# Road Rush Algorithm Lab

The Algorithm Lab is the sidebar beside the Road Rush game. It lets you choose the collision algorithm, switch eight overlays on and off while the game runs, and read live measurements. On narrow screens it appears below the game; the panel can be collapsed with the chevron in its header.

Everything the lab shows is read from the `CollisionResult` that the selected algorithm produced for the current frame, together with the exact AABB map that was passed to it. Overlays never run candidate generation or AABB tests themselves, so they cannot change a collision outcome.

## Candidate pairs versus actual collisions

| Term | Meaning |
|---|---|
| **Candidate pair** | A pair of vehicles the broad phase decided *might* collide. Brute Force produces every unique pair (n(n−1)/2). Spatial Grid produces only pairs that share at least one grid cell. |
| **AABB check** | One execution of the shared inclusive AABB intersection test. Exactly one check is run per candidate pair. |
| **Actual collision** | A candidate whose AABBs really intersect (edge contact counts). Only actual collisions can end a run, and only when the player is one of the two vehicles. |

A candidate pair is therefore never a collision by itself. Both algorithms use the same AABB function and must report the same set of actual collisions; they differ only in how many candidates they generate and test.

## Visualization options

Each checkbox toggles one overlay immediately, even while the game is paused. Options marked *grid only* are dimmed and inactive when Brute Force is selected (their checked state is remembered).

| Checkbox | What is drawn | Data source |
|---|---|---|
| Show Bounding Boxes | An outline of the exact AABB of the player (blue) and each traffic vehicle (green). A vehicle in a confirmed collision is outlined in red. | The `Map<int, Aabb>` given to the algorithm this frame (`CollisionProvider.lastBounds`) |
| Show Candidate Pair Lines | A yellow line between the centers of the two vehicles of every candidate pair. | `CollisionResult.candidates` |
| Show Spatial Grid *(grid only)* | The grid lines, at the cell size the algorithm used, in the game's own coordinate system. | `CollisionResult.cellSize` |
| Show Occupied Grid Cells *(grid only)* | Orange cells that contain at least one vehicle. | `CollisionResult.cells` |
| Show Queried Grid Cells *(grid only)* | Cyan cells shared by two or more vehicles. These are the buckets in which pair enumeration produced candidates. | `CollisionResult.queriedCells` |
| Show Collision Highlights | A red fill and outline on each vehicle in a confirmed collision, plus a red line between the pair. | `CollisionResult.confirmed` |
| Show Detection Zones *(grid only)* | A dashed teal rectangle around the block of cells each vehicle is registered in; this is the only region in which that vehicle can be paired with another. | `CollisionResult.footprints` |
| Show Algorithm Statistics | Shows or hides the live statistics section of the sidebar. | `CollisionProvider.statistics` |

Brute Force has no spatial structure, so it has no grid, cell, or zone data to draw; every vehicle is simply compared with every other.

### Colors

| Color | Meaning |
|---|---|
| Blue | Player AABB |
| Green | Traffic AABB |
| Yellow | Candidate pair line |
| Red / orange-red | Actual (confirmed) collision |
| Purple | Grid lines |
| Cyan | Queried cell (shared by 2+ vehicles) |
| Orange | Occupied cell |
| Teal (dashed) | Detection zone |

The same legend is shown in the sidebar.

## Live statistics

All values come from real gameplay frames; nothing is hard-coded.

| Statistic | Definition |
|---|---|
| Active Vehicles | AABBs given to the algorithm on the latest frame (player plus traffic on the road). |
| Candidate Pairs | Pairs produced by candidate generation on the latest frame. |
| AABB Checks | AABB tests executed on the latest frame (equal to Candidate Pairs by construction). |
| Actual Collisions | Confirmed intersecting pairs on the latest frame. The bracket shows the session total of contact *onsets*, so brief traffic-to-traffic overlaps are not lost between display updates. |
| Active Grid Cells | Spatial Grid only: cells containing at least one vehicle. The bracket shows how many are shared by two or more vehicles. Shown as *n/a* for Brute Force. |
| Algorithm Execution Time | Mean, over the last 120 frames, of the algorithm's own timer, which covers candidate generation plus AABB checks. Rendering, game logic, and result wrapping are excluded. The peak over the same window is shown beneath the table. |

Counters and timing are recorded every frame; the sidebar is refreshed about ten times per second (and immediately on pause, crash, restart, or algorithm change) so the numbers stay readable. Changing the algorithm or cell size restarts the timing window so that an average always describes one configuration.

Timer resolution depends on the platform. Native builds provide sub-microsecond ticks; browser builds expose a much coarser clock, so very small times can read as zero there.

## Switching algorithms

The algorithm can be changed at any time, including during play. Candidate generation is stateless and recomputed from scratch every frame, and both algorithms feed the same AABB test, so switching changes only which candidates are generated; the vehicles, spawning, score, and collision outcomes are untouched. This is covered by a test that runs the same seeded game with and without a mid-run switch and compares the results.

## Overlays and performance

The painter is created once and repaints through a listenable (game frame, collision update, or checkbox change); no widget tree is rebuilt per frame. Paint objects are reused, and with every overlay disabled the debug renderer does no drawing work. Collision detection runs identically whether overlays are on or off.
