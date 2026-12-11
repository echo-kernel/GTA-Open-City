# Open City Games

This repository contains **two separate Godot projects**:

- [Open City](open_city/) — 3D open-world driving and action game.
- [Arena Strike](arena_strike/) — independent 2D jetpack arena shooter.

They share one GitHub repository and one CI workflow, but each has its own `project.godot`, main scene, scripts, Android package ID, export preset and APK.

## Android builds

GitHub Actions builds and uploads two independent artifacts:

- `OpenCity-Android-APK`
- `ArenaStrike-Android-APK`

Open the latest successful workflow run under Actions to download each APK separately.

## Build locally

Use Godot 4.3 and the Android export templates. Open `open_city/project.godot` or `arena_strike/project.godot` as two different projects.
