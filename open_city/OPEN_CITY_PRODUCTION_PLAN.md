# Open City — production plan

This project is developed on the `open-city-development` branch. The `main` branch and the independent `arena_strike/` project are out of scope and must not be modified by Open City work.

## Product target

Build an original, mobile-first, third-person open-world crime/action sandbox inspired by the broad genre conventions of GTA (not copied maps, characters, missions, logos, music, or assets). Deliver a standalone Android APK and a browser-playable build. The city must feel like a connected place rather than a small arena or a collection of floating props.

## City scale and layout

- First playable city target: approximately 400 m × 400 m, surrounded by a continuous sandy coastline and ocean.
- Expand toward a larger streamed city after the first district is stable; do not load an unlimited city into memory.
- Road grid: 40 m block spacing, continuous asphalt, readable lane markings, sidewalks/curbs, intersections and collision-safe junctions.
- Districts: downtown/commercial, residential, industrial/port, civic/emergency services, airport and beach promenade.
- Landmark buildings must occupy reserved sites at road intersections; building placement must never overlap roads, shops, mission spaces or the player spawn.
- Every visible building, vehicle and pedestrian must have a validated ground contact and sensible collision bounds. No floating props, invisible road blockers or buried vehicles.
- Coast must be walkable and driveable up to the beach edge, with visible water beyond it; the ocean is not a substitute for a city boundary wall.

## Core gameplay systems

1. On-foot movement: responsive virtual joystick, separate camera-look region, jump/sprint, grounded physics, animation state machine and safe respawn.
2. Vehicles: enter/exit, distinct on-foot and driving HUDs, steering/throttle/brake/reverse, stable wheel contact, camera follow, collision and damage.
3. City traffic: lane-following cars and buses with route waypoints, yielding/avoidance and despawn/LOD outside the active area.
4. Pedestrians: small active population near the player, sidewalk routes, idle/walk cycles and distance-based simulation.
5. Police: wanted level, pursuit/search states, road-aware vehicles, helicopter support and clear escape rules.
6. Missions/economy: multiple mission types, checkpoints, rewards, shops, health, vehicle repair and persistent progress.
7. World interaction: map/minimap, landmarks, garages, hospital, police station, airport, port and enterable interiors as later milestones.

## Technical architecture

- Engine: Godot 4.x, GDScript, standalone `open_city/` project.
- Android-first renderer: Compatibility renderer for broad device support; test Mobile renderer separately on supported devices before switching.
- Stream world content by district/chunk; activate physics, NPC AI and traffic only around the player.
- Use mesh LOD/visibility ranges, occlusion culling where useful, MultiMesh for repeated scenery, baked lighting and texture compression.
- Use simple primitive collision geometry, not detailed render meshes, for buildings and navigation.
- Keep world coordinates moderate; use origin shifting only if later world scale requires it.
- Browser build is a separate export target and must be tested for input, memory and asset loading; it is not assumed to match Android performance.

## Performance and quality budgets

- Target 30 FPS on mid-range Android as the first release baseline; offer low/medium/high settings.
- Keep a bounded active area: only nearby chunks, pedestrians and traffic simulate.
- Profile frame time, memory, draw calls, physics bodies and load hitches on real hardware.
- Use deterministic automated checks for map bounds, minimum building count, ground alignment, vehicle availability, bus movement and player respawn.
- Never call a build successful merely because the workflow started. Verify the final APK artifact and install/run smoke tests.

## Milestones

- M0 — isolate Open City on its own branch and preserve Arena Strike on main.
- M1 — enlarge and stabilize the coastal city blockout; fix ground, roads, coast and collision validation.
- M2 — replace placeholder landmarks/shops with distinct authored architecture and add district identity.
- M3 — improve vehicle physics and traffic lanes; add more vehicle classes and driving HUD.
- M4 — scale pedestrians, police behavior, missions and world interactions.
- M5 — introduce district streaming, LOD/occlusion and performance settings.
- M6 — Android + browser builds, artifact verification, device testing and release packaging.

## Non-negotiable regression checks

- Arena Strike files and workflow on `main` remain untouched.
- No city building, bus, car or pedestrian may float, sink through roads, or spawn inside a blocker.
- All roads connect and all four coast edges have beach/ocean transitions.
- Mobile controls must be thumb-friendly and must not cover the driving controls.
- Each feature must be tested before expanding scope.
