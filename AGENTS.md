# Warsaw (Godot 4.8) — Agent & Studio Engineering Rules

This project inherits the root studio mandate in `../AGENTS.md` and `.agents/rules/warsaw-autonomous-studio.md`.

## Core Invariants
1. **Player-Initiated Combat Only:** No NPC (police, rivals, mission enemies, reinforcements) may initiate offensive combat. Every offensive attack check must pass through `CombatInitiationGate.can_group_retaliate(group_id)`.
2. **Typed GDScript Default:** Write strictly typed GDScript across `scripts/`. Use `preload(...)` for sibling scripts and `get_node_or_null("/root/...")` for autoloads so `--script` headless tests compile cleanly without requiring a pre-warmed editor class cache.
3. **Autonomous Asset Pipeline:** Reuse existing assets → public CC0/MIT/CC-BY libraries → Blender 5.3 procedural generation (`tools/blender_process_asset.py`) → temporary substitutes logged in `TEMPORARY_ASSETS.md`. Every asset must be registered in `ASSET_REGISTRY.json` and verified via `--headless --import`.
4. **Jolt Physics & Clean Collisions:** Keep `Jolt Physics` and the 8 named 3D collision layers (`world_static`, `player`, `npc`, `vehicle`, `dynamic_prop`, `water`, `interactable`, `ragdoll`).
5. **Minimal Gameplay HUD:** Controls stay in Settings (`H`) and telemetry stays behind `F3` (`DevDiagnosticOverlay`, hidden by default).
6. **Zero-Error Verification Gate:** Run `node WarsawGodot4/tools/verify_pipeline.mjs` before reporting any milestone complete. All tests must exit 0 with 0 script errors and 0 ObjectDB leaks.
