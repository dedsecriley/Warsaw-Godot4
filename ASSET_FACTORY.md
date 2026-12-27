# Warsaw Autonomous Asset Factory

The **Warsaw Autonomous Asset Factory** (`WarsawGodot4/tools/asset_factory/`) is a reusable, script-driven asset acquisition, procedural generation, character variant, audio normalization, and Godot 4.8 import pipeline.

## Architecture & Scripts

| Tool | Purpose |
| :--- | :--- |
| `tools/asset_factory/providers.mjs` | Configurable public provider registry (`Poly Haven`, `ambientCG`, `Freesound`, `Kenney`, `Quaternius`, `OpenGameArt`) with license & attribution metadata. |
| `tools/asset_factory/asset_discovery.mjs` | Live provider health check, search, SHA-256 deduplication cache (`.asset_cache/sha256_index.json`), verified download, and material manifest writer. |
| `tools/asset_factory/blender_generators.py` | Deterministic-seed (`--seed`) Blender 5.3 generator for 15 asset categories (`building`, `house_shop`, `road_sidewalk`, `streetlight`, `traffic_sign`, `furniture`, `door_window`, `fence`, `rock`, `tropical_vegetation`, `bridge`, `modular_interior`, `env_prop`, `vehicle`, `equipment_prop`) with UVs, Principled BSDF materials, `-colonly` collision proxies, and `.meta.json`. |
| `tools/asset_factory/character_pipeline.py` | Blender 5.3 rigged character variant pipeline preserving the 43-bone `CharacterArmature` + 17 compatible animations while generating uniform/clothing PBR variants (`police_blue`, `civilian_tropical`, `cartel_olive`, `paramedic_white`). |
| `tools/asset_factory/audio_pipeline.mjs` | Procedural WAV DSP + **FFmpeg 9.1** (`silenceremove` + `loudnorm` + OGG Vorbis 44.1 kHz + `ffprobe` metadata). |
| `tools/asset_factory/run_factory_build.mjs` | End-to-end orchestrator that acquires/generates the full baseline asset pack, runs Godot 4.8 `--headless --import`, and updates `ASSET_MANIFEST.json` + `ASSET_REGISTRY.json`. |
| `scripts/ui/asset_browser_panel.gd` | In-engine `F4` Asset Browser with search, category filters, live 3D/Texture/Audio preview, and full metadata inspection. |
| `scenes/AssetFactoryTest.tscn` | Playable Godot 4.8 showcase scene demonstrating all factory assets in one scene. |

## Provider Status & Honest Limitations

- **Poly Haven (`CC0-1.0`):** `ONLINE` via official REST API (`api.polyhaven.com`). Used for verified 1K PBR materials (Diffuse, Normal, Roughness, ARM, AO).
- **ambientCG (`CC0-1.0`):** `ONLINE` via official APIv2 (`ambientcg.com/api/v2/full_json`).
- **Freesound (`CC0 / CC-BY`):** `API_KEY_REQUIRED` — requires `FREESOUND_API_KEY` environment variable; audio pipeline uses procedural DSP + FFmpeg 9.1 fallback until a key is provided.
- **Kenney / Quaternius / OpenGameArt:** `CATALOG_ONLY` (no public JSON search API; existing CC0 Quaternius & Kenney assets are reused directly from `WarsawGodot4/assets/`).
- **Procedural Visual Quality Note:** Blender procedural generators produce clean, UV-mapped, collision-equipped modular geometry suitable for greybox/stylized/mid-poly open-world assembly; photogrammetry/sculpted hero assets remain tracked in `TEMPORARY_ASSETS.md` for future upgrades.

## Reproducible Commands

```powershell
# Check live provider status
node WarsawGodot4/tools/asset_factory/asset_discovery.mjs check-providers

# Rebuild & re-import full Asset Factory pack
node WarsawGodot4/tools/asset_factory/run_factory_build.mjs

# Generate a single deterministic Blender asset
& "C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --python "WarsawGodot4/tools/asset_factory/blender_generators.py" -- building "WarsawGodot4/assets/factory/buildings/Custom.glb" --seed 99

# Open showcase scene in Godot 4.8 (press F4 for Asset Browser)
& "C:\Users\comet\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "WarsawGodot4" "res://scenes/AssetFactoryTest.tscn"
```
