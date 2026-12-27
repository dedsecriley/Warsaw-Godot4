# Warsaw (Godot 4) — Test Plan & Reproducible Commands

## Reproducible Launch & Test Commands
- **Import / Reimport Assets (Headless):**
  ```powershell
  & "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "WarsawGodot4" --import
  ```
- **Run Automated Headless Test Suite:**
  ```powershell
  & "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "WarsawGodot4" --script "res://scripts/tests/run_godot_tests.gd"
  ```
- **Smoke-Launch Main Scene (Headless 30 frames):**
  ```powershell
  & "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "WarsawGodot4" --quit-after 30
  ```
- **Launch Playable Forward+ PC Window:**
  ```powershell
  & "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "WarsawGodot4"
  ```

## Automated Verification Coverage (`run_godot_tests.gd`)
1. `CombatInitiationGate`: Closed by default for `police`, `safehouse_crew`, `nemesis`; opens only for attacked group; preserves rival grudge across save/restore and across encounter resets.
2. `TrafficVehicle`: Forward-cone braking detects Wilhelm in lane ahead, ignores behind and sidewalk positions.
3. `WilhelmController`: Rigged `Character_Soldier.gltf` hides all 14 built-in weapons on `Fists`, shows only `Pistol` on Slot 2, and shows only `Sniper` on Slot 3.
4. `ASSET_REGISTRY.json`: All registered `res://` assets exist on disk and have `importStatus == "imported_ok"`.
5. `Main.tscn` & `DevDiagnosticOverlay`: Clean GDScript compilation, zero runtime errors, zero leaked `ObjectDB` instances on exit.
