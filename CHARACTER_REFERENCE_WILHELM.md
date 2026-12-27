# Wilhelm — Character Reference Sheet (Warsaw / Puerto Solís)

## 1. Identity & Consistent Visual Design
- **Name:** Wilhelm (Protagonist — consistent across exploration, combat, driving, and cinematics)
- **Hero Asset:** `res://assets/factory/characters/Wilhelm_Hero.glb` (20,805 triangles)
- **LOD1 Asset:** `res://assets/factory/characters/Wilhelm_Hero_LOD1.glb` (decimated ~48% ratio, preserving 43-bone skin weights)
- **Reusable Godot Scene:** `res://scenes/characters/Wilhelm.tscn` (shares `HumanoidBase.tscn` rig architecture with NPCs)
- **License & Provenance:** `CC0-1.0` — processed via `tools/asset_factory/build_wilhelm.py` (Blender 5.3) from the verified CC0 43-bone Quaternius humanoid base rig.

### Coastal Outfit & PBR Material Palette
| Zone | Base Color (Linear RGB) | Roughness | Metallic |
| :--- | :--- | :--- | :--- |
| Weathered Coastal Tactical Jacket | `(0.13, 0.17, 0.23)` Charcoal-Navy | `0.76` | `0.04` |
| Field Cargo Trousers | `(0.32, 0.29, 0.22)` Olive-Khaki | `0.82` | `0.00` |
| Boots & Rig Belt | `(0.10, 0.08, 0.07)` Dark Leather | `0.52` | `0.08` |
| Skin / Face | `(0.76, 0.56, 0.44)` Warm Natural | `0.58` | `0.00` |
| Hair / Brows | `(0.14, 0.10, 0.07)` Dark Brown | `0.68` | `0.00` |
| Equipment Hardware | Metal PBR | `0.36` | `0.78` |

## 2. Skeleton, Sockets & Collision
- **Armature:** 43-bone `CharacterArmature` (`Root`, `Hips`, `Abdomen`, `Torso`, `Neck`, `Head_2`, full left/right arms + 5-finger joints, legs, feet, pole targets).
- **Equipment Attachment Points (`BoneAttachment3D`):**
  - `RightHandSocket` → `Index1.R` (primary weapon/tool grip)
  - `BackHolsterSocket` → `Torso` (stowed long gun / backpack)
  - `HeadSocket` → `Head_2` (headgear / look-at anchor)
- **Collision:** `CapsuleShape3D` (`r = 0.42 m`, standing `h = 1.80 m`, crouching `h = 1.15 m`) on Jolt Layer 2 (`player`), plus `PhysicalBoneSimulator3D` ragdoll on Layer 8 (`ragdoll`).
- **Facial / Head Expression Driver:** Procedural `Head_2` / `Neck` expression states (`neutral`, `focused`, `alert`, `pain`, `speaking`).

## 3. Verified 27-Animation Catalog (`Wilhelm_Hero.glb`)
- **Base CC0 Clips (17):** `Death`, `Duck`, `HitReact`, `Idle`, `Idle_Shoot`, `Jump`, `Jump_Idle`, `Jump_Land`, `No`, `Punch`, `Run`, `Run_Gun`, `Run_Shoot`, `Walk`, `Walk_Shoot`, `Wave`, `Yes`
- **Phase 1 Authored / Retargeted Clips (10):** `Jog`, `Strafe_Left`, `Strafe_Right`, `Turn_Left`, `Turn_Right`, `Climb`, `Vault`, `Swim`, `Vehicle_Enter`, `Vehicle_Exit`

## 4. Honest Visual Quality Assessment
- Wilhelm is a **fully rigged, 3D animated, non-placeholder character** (zero sprites, capsules, or stick figures).
- **Known Limitation:** The base mesh originates from a CC0 stylized-proportional humanoid rig rather than a photorealistic 3D-scanned MetaHuman with facial blendshape FACS rigs. Facial animation is currently head/neck posture-driven until a CC0/licensed high-poly blendshape head rig is acquired.
