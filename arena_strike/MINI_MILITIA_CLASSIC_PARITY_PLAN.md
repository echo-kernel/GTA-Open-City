# Arena Strike — Mini Militia Classic parity rebuild

## Goal and honesty standard
Build a high-fidelity, original-asset 2D jetpack arena shooter inspired by the feel and control language of Mini Militia Classic. It must not reuse proprietary source code, ripped sprites, sounds, maps, logos, or UI assets. The goal is to reproduce the broad player experience with original artwork and implementation—not to claim an exact copy of protected assets.

A screenshot is accepted as progress only when it is captured from the actual running Godot game. Concept art and mock screenshots do not count.

## Reference research baseline
The official Mini Militia Classic App Store description confirms:
- 2D cartoon-themed side-view combat.
- Dual-stick controls and rocket boots.
- Default dual wielding, melee, grenades, loadouts and special abilities.
- Online and offline LAN multiplayer for up to 12 players.
- Team and multi-team play, maps and modes including CTF, VIP and PTB.
- Weapon pickups and broad weapon variety.

The Classic controls/settings community documentation also identifies custom button placement and sizing, HUD opacity, aim/movement inversion, fire and melee button options, viewport styles, adaptive zoom and scope controls.

## Visual benchmark
- Silhouette-first doodle/cartoon soldiers with readable helmet, face/visor, vest, backpack/rocket unit, hands, weapon, boots and clear team colors.
- Distinct idle, run, jump, fall, jetpack thrust, aim, recoil, reload, melee, throw, hurt, death and respawn poses.
- Articulated limbs and weapon alignment must follow aim direction; characters must not look like rigid rectangles.
- Multi-layer side-scrolling backgrounds with parallax, foreground terrain silhouettes, detailed platform edges, surface variation, props and map-specific palettes.
- Readable HUD hierarchy: compact health/fuel, score/kills, timer, team indicators, weapon/ammo, grenades and objectives.
- Mobile landscape layout with two independently draggable thumbsticks, movable/resizable/opacity-adjustable buttons, and safe screen margins.

## Gameplay benchmark
- Independent horizontal movement and aiming, including moving one direction while shooting the other.
- Jetpack fuel consumption, recharge, acceleration, gravity, air control and predictable landing.
- Platform collision, slopes/edges where supported, one-way platforms, no clipping through terrain.
- Distinct weapon behavior: rate of fire, spread, recoil, projectile speed, damage, reload, magazine/reserve, pickup and dual wield rules.
- Grenade arc, bounce, fuse, blast radius and knockback.
- Melee range, cooldown and hit feedback.
- Health, damage, invulnerability window, deaths, respawn and match end states.
- AI that navigates platforms, uses jetpack, tracks targets, takes cover and has fair accuracy.
- Survival, FFA, Team Battle, CTF, VIP Escort and Plant the Bomb with explicit win/lose conditions.
- Map layouts must be traversable and visually distinct; pickups and objectives must spawn on reachable surfaces.

## Multiplayer and reliability
- Local deterministic simulation first; then LAN session discovery, lobby, ready state, authoritative host simulation, interpolation and disconnect handling.
- 12-player target is a later networking milestone, not something to claim until tested.
- 60 FPS target on ordinary Android hardware; quality presets and reduced particle/background detail on weaker devices.
- Touch input must be tested on a real phone in landscape, not inferred from desktop screenshots.

## Required validation gates
1. Godot import and parse succeeds with no script errors.
2. Headless gameplay smoke test checks movement, jump, fuel, firing, damage, reload, grenades, collision and mode transitions.
3. Automated rendered captures include lobby and at least three live gameplay states: grounded combat, airborne jetpack combat and weapon/objective interaction.
4. Inspect the actual PNGs at native resolution; reject placeholder/basic geometry as final art.
5. Android export succeeds and APK installs/launches on device.
6. Compare side-by-side against user-provided Classic reference screenshots; list remaining visual/mechanical gaps before claiming parity.

## Current milestone
- Dedicated branch: arena-strike-classic-rebuild.
- Replaced the block-like soldier drawing with a more layered original soldier illustration: helmet/visor, armor, straps, backpack, jet exhaust, articulated legs, boots, arms and rifle profile.
- This is an incremental sprite-rendering milestone only. It does not yet establish full Mini Militia Classic parity, multiplayer, or verified Android performance.
