# Warsaw (Godot 4) — Agent & Engineering Rules

1. **Typed GDScript Only by Default:** Annotate variables, parameters, and return types. Use Godot `Resource` subclasses for data-driven definitions (weapons, styles, missions) and signals for decoupled communication.
2. **Preserve Both Projects:** Never break the original web build (`../src/`, `../index.html`) while evolving `WarsawGodot4/`.
3. **Player-Initiated Combat Gate Is Mandatory:** Every NPC attack (police, rivals, safehouse crew, reinforcements) MUST check `CombatInitiationGate.can_group_retaliate(group_id)` before dealing damage or launching a duel.
4. **Asset Licensing & Registry:** Never add unverified or unlicensed assets. Update `ASSET_REGISTRY.json` whenever adding files to `WarsawGodot4/assets/`.
5. **Clean Gameplay Viewport:** Keep debug metrics behind `F3` (`DevDiagnosticOverlay`) and controls behind `H` (Settings Menu).
6. **Verify Before Reporting:** Run `run_godot_tests.gd` and `--quit-after 30` in Godot 4.8 headless mode after every change; report zero-leak, zero-error output.
