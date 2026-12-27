# Warsaw (Godot 4.8) — Temporary & Procedural Substitutes Tracker

Per the studio quality rules (`AGENTS.md`), no primitive box/capsule/plane is treated as a final production asset. Every temporary placeholder currently active in `WarsawGodot4/` is tracked below until replaced by a licensed CC0/MIT/CC-BY or Blender-generated 3D `.glb` asset.

| ID | Current Implementation | Location | Reason Temporary | Target Replacement Phase |
| :--- | :--- | :--- | :--- | :--- |
| `TEMP-001` | Procedural `BoxMesh` Puerto Solís exterior buildings (Clínica Solís, Escuela del Mar, Café Brisa, Hotel Palma) | `scripts/world/puerto_solis_world.gd` | Blocking out town layout & collision bounds first | Phase 3 — Modular Costa Rican colonial/tropical `.glb` buildings with interiors |
| `TEMP-002` | Procedural `BoxMesh` Casa Segura safehouse walls & roof | `scripts/world/puerto_solis_world.gd` | Solid doorway & furnished interior collision testbed | Phase 3 — Authored Blender `.glb` safehouse architecture + door frames |
| `TEMP-003` | Flat `BoxMesh` ground, asphalt roads, bridge & overlook staircase/ramp | `scripts/world/puerto_solis_world.gd` | Phase 1 Jolt locomotion/stair/slope validation | Phase 3 — Heightmap terrain, PBR road textures (ambientCG/Poly Haven), sculpted bridge |
| `TEMP-004` | Translucent `BoxMesh` Río Claro water plane | `scripts/world/puerto_solis_world.gd` | Phase 1 swimming buoyancy volume | Phase 3 — Animated PBR water shader with reflections, foam, and currents |
| `TEMP-005` | `BoxMesh` wooden crates, barrel, and vaultable fences | `scripts/world/puerto_solis_world.gd` | Phase 1 rigid-body push & vault test props | Phase 2/3 — Blender-generated destructible crate/barrel/fence `.glb` assets |
| `TEMP-006` | ~~`Character_Hazmat.gltf` standing in for Street Police Officer~~ **RESOLVED (Phase 0/1)** → `PoliceOfficer_CR.glb` | `scripts/world/puerto_solis_world.gd` | Replaced with dedicated Fuerza Pública uniform rig (`43` bones, `17` animations) | Resolved |
| `TEMP-007` | Missing tropical vegetation (palms, ferns, bushes, rocks) | `scripts/world/puerto_solis_world.gd` | Not yet populated in Godot build | Phase 3 — CC0/Blender instanced tropical foliage (`MultiMeshInstance3D`) |
