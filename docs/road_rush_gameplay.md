# Road Rush Gameplay

Road Rush is a playable endless top-down racing game. The player controls a distinct car near the bottom of a four-lane scrolling highway. Traffic and coins enter from above and travel down-screen. Traffic is removed after leaving the viewport.

## Controls and game states

- Desktop: Left/Right Arrow or A/D steer; Space pauses or resumes.
- Touch: left and right hold/tap controls plus horizontal swipes.
- Ready → Playing → Paused → Playing; a confirmed player/traffic AABB intersection transitions to Game Over. Restart returns to Playing with a clean session. Main Menu returns to Ready and the app Dashboard.
- The Ticker provides elapsed time. The game engine clamps large frame deltas and advances movement, spawn timers, road scroll, distance, score, collectibles, and difficulty using delta time.

## Progression and spawning

Score increases with traveled distance and collected coins. Current speed and traffic difficulty increase with distance. Spawn intervals decrease to a lower bound. A spawn is skipped when each lane has an obstacle near the entrance; this prevents a full set of simultaneous unavoidable arrivals. Coins are placed in a lane that is clear near the entrance. The best score is stored on-device using shared_preferences.

## Collision integration

Each gameplay update builds AABBs for the player (stable ID 0) and traffic entities. The selected Brute Force or Spatial Grid algorithm generates candidates, and the shared inclusive AABB predicate confirms them. A confirmed pair containing the player ends the run. Coin collection uses a separate overlap check and does not count as a traffic collision. The Algorithm Lab sidebar draws bounds, candidate links, grid data, and collision highlights from that same result and reports live statistics; see [algorithm_lab.md](algorithm_lab.md). Overlays never affect collision outcomes. Leaving the screen mid-run pauses the game so that returning to it never shows a frozen run.

## Limits

Cars are axis-aligned rectangles, traffic follows simple lanes, and no continuous collision detection or realistic physics is modeled. Benchmark Lab remains separate and uses its own seeded, non-animated datasets.
