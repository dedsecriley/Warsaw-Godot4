# Warsaw — Architecture Audit (Phase 0)

## 1. Engine, Toolchain & Host Baseline
- **Engine:** Godot `4.8.stable.official.6b1d9928d` (`C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\`)
- **Renderer:** `forward_plus` with 4× MSAA and ACES Filmic tone mapping (`project.godot`).
- **Host GPU:** NVIDIA GeForce RTX 5050 Laptop GPU (`8151 MiB` VRAM).
- **Offline Conversion Tool:** Blender `5.3` (`scripts/blend_to_glb.py` in repository root).
- **Language Policy:** Typed GDScript by default (`class_name`, explicit static types). C# / GDExtension deferred unless profiling demonstrates a CPU hotspot.
- **Git Baseline Checkpoint:** Commit `36f2128` (`main`, `https://github.com/dedsecriley/Warsaw`).

## 2. Repository Dual-Project Structure
The workspace preserves the original playable Three.js web build (`src/`, `index.html`, live on `warsaw-nu.vercel.app`) while building the native PC Godot 4 project cleanly in `WarsawGodot4/`:
- **`WarsawGodot4/` (Primary Godot 4.8 PC Target):**
  - `project.godot`: Forward+ renderer, Input Map, and Autoload singletons.
  - `scenes/Main.tscn`: Entry scene hosting `PuertoSolisWorld`.
  - `scripts/autoload/combat_initiation_gate.gd`: Shared single-source-of-truth combat initiation gate (`CombatInitiationGate`).
  - `scripts/autoload/save_manager.gd`: JSON checkpoint persistence (`SaveManager`).
  - `scripts/player/wilhelm_controller.gd`: `CharacterBody3D` player controller with rigged 43-bone `Character_Soldier.gltf`, weapon-node switching (`Fists`, `Pistol`, `Sniper`), and `SpringArm3D` collision-aware camera.
  - `scripts/traffic/traffic_vehicle.gd`: Lane-following `CharacterBody3D` vehicle with forward-cone braking for Wilhelm/vehicles and intersection yield.
  - `scripts/combat/police_duel_controller.gd`: In-place street confrontation with `Oficial Calderón` gated on player-initiated combat.
  - `scripts/world/puerto_solis_world.gd`: Puerto Solís neighborhood, Casa Segura furnished safehouse, Prologue cutscene, and clean minimal HUD.
  - `scripts/ui/dev_diagnostic_overlay.gd`: Toggleable `F3` developer diagnostic overlay (FPS, frame time, draw calls, physics state, combat gate).
  - `scripts/tests/run_godot_tests.gd`: Headless Godot 4.8 automated verification suite.
- **Reusable Legacy Three.js Logic (`../src/systems/`):**
  - `MartialArtsRoster.js`: 4 martial arts styles (`Flowing Crane`, `Iron Tide`, `Boa Lock`, `Viper Tempo`), frame data (`startup`/`active`/`recovery`), signatures, and finishers — ready to port to Godot `Resource` definitions (`MoveData`, `FightingStyleResource`).
  - `InjurySystem.js`: Modular 6-limb damage model (`head`, `torso`, `arms`, `hands`, `legs`, `feet`) and 4-level blood/gore accessibility setting — ready to port to `DamageComponent`.
  - `MissionSystem.js`: Mission 01 state machine (Prologue → Travel → Safehouse Inspect → 2-Wave Standoff/Duel → Epilogue → Free Exploration).
  - `ArenaDuelSystem.js`: 160ms input buffer, cancel windows, guard-counter parry window, and timed Finisher prompt.

## 3. System Status Matrix (Audit)
| Subsystem | Current State in `WarsawGodot4/` | Gaps / Next Phase |
| :--- | :--- | :--- |
| Core & Autoloads | Implemented (`CombatInitiationGate`, `SaveManager`) | Add typed `EventBus` signal hub |
| Player Controller | Implemented (`CharacterBody3D`, `SpringArm3D`) | Upgrade to `AnimationTree` blend spaces + `SkeletonIK3D` |
| Character Animation | Implemented (`AnimationPlayer` 17 clips, 14 weapon nodes) | Add upper/lower body layering & foot IK |
| Combat & Fighting Styles | Basic street duel (`PoliceDuelController`) | Port 4 styles & frame-data Resources from `MartialArtsRoster.js` |
| Equipment & Inventory | 3 slots (`Fists`, `9mm Pistol`, `Scoped Sniper`) | Port full weapon Resources, reload, scope, throwables |
| Damage & Injury | Scalar HP (`0–100`) | Port 6-limb `InjurySystem` & configurable blood modes |
| Traffic & Vehicles | Lane AI braking + parked `.glb` cars | Add drivable `VehicleBody3D` + road graph intersections |
| NPC Intelligence | Standoff guards + street officer | Port daily routines, context conversations (`E`), personal-space avoidance |
| World & Cinematics | Puerto Solís + Casa Segura + Prologue camera | Add PBR textures, rain wetness, day-night cycle, AnimationPlayer cutscenes |
| Dev Tools & Tests | `F3` diagnostic overlay + 5 headless tests | Add collision/mesh visualizers & FPS benchmark runner |
