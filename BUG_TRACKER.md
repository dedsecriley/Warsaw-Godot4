# Warsaw (Godot 4) — Bug Tracker & Known Issues

## Active / Open Issues
| ID | Severity | System | Description | Planned Fix |
| :--- | :--- | :--- | :--- | :--- |
| `BUG-001` | Medium | World / Graphics | Town buildings in `puerto_solis_world.gd` currently use untextured `StandardMaterial3D` boxes instead of imported `.fbx`/`.glb` architectural meshes and PBR textures. | Phase 4: Import `Building1-4.fbx` / `House1-2.fbx` and CC0 PBR asphalt/stucco maps. |
| `BUG-002` | Medium | Animation | `WilhelmController` currently drives `AnimationPlayer` directly rather than an `AnimationTree` blend space + `SkeletonIK3D` left-hand rifle grip. | Phase 1: Add `AnimationTree` and `SkeletonIK3D`. |
| `BUG-003` | Medium | Vehicles | Parked cars are `StaticBody3D` and traffic cars are AI-only; Wilhelm cannot yet enter/drive vehicles inside `WarsawGodot4/`. | Phase 2: Implement drivable `VehicleBody3D` enter/exit flow. |
| `BUG-004` | Low | Build / Export | Godot 4.8 Windows Export Templates are not installed locally, so standalone `.exe` export is pending template download. | Phase 4: Install Godot 4.8 export templates. |

## Resolved in Baseline
| ID | System | Resolution |
| :--- | :--- | :--- |
| `FIX-001` | Character Weapons | Hidden all 14 built-in weapon nodes on `Character_Soldier.gltf` by default; switching `1/2/3` cleanly toggles `[]`, `["Pistol"]`, `["Sniper"]` (verified by headless test). |
| `FIX-002` | Combat Gate | Routed police & safehouse enemy retaliation through `CombatInitiationGate` autoload so no NPC attacks first (verified by headless test). |
| `FIX-003` | Headless Compilation | Replaced direct autoload symbol lookups with `get_node_or_null("/root/CombatInitiationGate")` so scripts compile cleanly in both runtime and `--script` headless tests with 0 object leaks. |
