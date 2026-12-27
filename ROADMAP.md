# Warsaw — Godot 4 Implementation Roadmap

## Phase 0 — Architecture & Repository Audit (Complete)
- Verified Godot `4.8.stable.official` Forward+ baseline and host RTX 5050 GPU.
- Generated `ASSET_REGISTRY.json` (23 imported assets verified), `ARCHITECTURE.md`, `GAME_DESIGN.md`, `BUG_TRACKER.md`, `PERFORMANCE_BUDGET.md`, `TEST_PLAN.md`, `AGENTS.md`.
- Added toggleable `F3` Developer Diagnostic Overlay and headless Godot 4.8 verification suite.

## Phase 1 — Character AnimationTree, Hand IK & Full Equipment Resources
- Upgrade `WilhelmController` from `AnimationPlayer` to `AnimationTree` (`StateMachine` + `BlendSpace1D` locomotion + upper-body aim/combat layer).
- Define Godot `Resource` classes (`WeaponResource`, `FightingStyleResource`, `MoveDataResource`) and port the remaining weapons (scoped sniper overlay, frag, molotov, C4, melee).

## Phase 2 — Drivable Vehicles, Lane Graph & Living NPC Routines
- Implement drivable `VehicleBody3D` cars (enter/exit, suspension, wet-road traction) plus lane-graph traffic with intersections and pedestrian yielding.
- Port Costa Rica locals with context-aware `E` conversations, personal-space separation, and rain shelter routines.

## Phase 3 — Full Martial Arts Arena Combat & Modular Injury System
- Port all 4 fighting styles, 160ms input buffer, guard-counter parries, throws, signatures, and skippable finishers into `PoliceDuelController` / `ArenaDuelSystem`.
- Port 6-limb `InjurySystem` and 4-mode blood/gore accessibility setting.

## Phase 4 — Visual Polish, Tropical Weather, Cutscenes & PC Export
- Add PBR textured roads/terrain (albedo/normal/roughness), dynamic rain puddles, day-night cycle, and `AnimationPlayer`-driven voiced cutscenes.
- Configure Godot 4.8 Windows Export Templates and ship a standalone PC `.exe` benchmarked at 60 FPS @ 1080p.
