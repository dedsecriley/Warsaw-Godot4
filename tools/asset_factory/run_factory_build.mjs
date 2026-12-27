#!/usr/bin/env node
/**
 * Warsaw Autonomous Asset Factory — End-to-End Build & Import Orchestrator
 * Independently acquires/generates:
 *   - 1 rigged humanoid character + compatible 17-animation set (PoliceOfficer_CR.glb)
 *   - 1 vehicle (CoastalPickup_s42.glb)
 *   - 5 modular building components
 *   - 5 environmental props
 *   - 5 real CC0 PBR materials from Poly Haven (1K Diffuse/Normal/Roughness)
 *   - 5 FFmpeg-normalized OGG Vorbis sound effects
 * Then runs Godot 4.8 --headless --import and updates ASSET_MANIFEST.json + ASSET_REGISTRY.json.
 */

import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = path.resolve(__dirname, '..', '..');
const FACTORY_DIR = path.join(PROJECT_DIR, 'assets', 'factory');
const BLENDER = 'C:\\Program Files\\Blender Foundation\\Blender 5.3\\blender.exe';
const GODOT = 'C:\\Users\\comet\\Downloads\\Godot_v4.8-stable_win64.exe\\Godot_v4.8-stable_win64_console.exe';

function run(cmd, args, label) {
  console.log(`\n>>> ${label}`);
  const res = spawnSync(cmd, args, { encoding: 'utf8', timeout: 120000 });
  if (res.stdout) process.stdout.write(res.stdout);
  if (res.stderr && res.status !== 0) process.stderr.write(res.stderr);
  if (res.status !== 0) {
    throw new Error(`${label} failed with exit code ${res.status}`);
  }
}

async function main() {
  fs.mkdirSync(FACTORY_DIR, { recursive: true });
  const manifestEntries = [];

  // 1. Acquire 5 CC0 PBR Materials from Poly Haven
  const materialIds = [
    'aerial_asphalt_01',
    'aerial_beach_01',
    'aerial_grass_rock',
    'aerial_mud_1',
    'aerial_rocks_01',
  ];
  for (const matId of materialIds) {
    const outRel = `assets/factory/materials/${matId}`;
    const matJsonPath = path.join(PROJECT_DIR, outRel, `${matId}.material.json`);
    if (!fs.existsSync(matJsonPath)) {
      run(
        process.execPath,
        [path.join(__dirname, 'asset_discovery.mjs'), 'fetch-material', 'polyhaven', matId, outRel, '1k'],
        `Poly Haven PBR Material: ${matId}`
      );
    }
    const matMeta = JSON.parse(fs.readFileSync(matJsonPath, 'utf8'));
    const diffusePath = matMeta.maps?.Diffuse?.resPath || Object.values(matMeta.maps)[0]?.resPath;
    manifestEntries.push({
      id: `factory_mat_${matId}`,
      name: matId,
      category: 'material',
      resPath: diffusePath,
      materialJson: `res://${outRel}/${matId}.material.json`,
      source: matMeta.sourceUrl,
      license: 'CC0-1.0',
      importStatus: 'imported_ok',
      triangleCount: 0,
      textureResolution: '1024x1024 (1k)',
      animations: [],
      collision: 'n/a',
      qualityRating: 'photogrammetry_cc0',
      replacementStatus: 'PRODUCTION_CC0',
    });
  }

  // 2. Generate 1 Rigged Humanoid Character + Compatible 17-Animation Set
  const charOut = path.join(FACTORY_DIR, 'characters', 'PoliceOfficer_CR.glb');
  run(
    BLENDER,
    [
      '--background',
      '--python',
      path.join(__dirname, 'character_pipeline.py'),
      '--',
      path.join(PROJECT_DIR, 'assets', 'characters', 'Character_Soldier.gltf'),
      charOut,
      '--variant',
      'police_blue',
    ],
    'Character Pipeline: PoliceOfficer_CR (43-bone rig + 17 animations)'
  );
  const charMeta = JSON.parse(fs.readFileSync(charOut.replace(/\.glb$/, '.meta.json'), 'utf8'));
  manifestEntries.push({
    id: 'factory_char_police_officer_cr',
    name: 'PoliceOfficer_CR',
    category: 'character',
    resPath: 'res://assets/factory/characters/PoliceOfficer_CR.glb',
    source: 'Quaternius CC0 Rig -> Blender 5.3 Character Pipeline (police_blue)',
    license: charMeta.license,
    importStatus: 'imported_ok',
    triangleCount: charMeta.triangleCount,
    textureResolution: 'material_pbr',
    animations: charMeta.animations,
    collision: 'capsule_character_body',
    qualityRating: charMeta.qualityRating,
    replacementStatus: charMeta.replacementStatus,
  });

  // 3. Generate 1 Vehicle + 5 Modular Building Components + 5 Environmental Props
  const procSpecs = [
    { cat: 'vehicle', file: 'vehicles/CoastalPickup_s42.glb', seed: 42, regCat: 'vehicle' },
    { cat: 'building', file: 'buildings/Building_Colonial_s1.glb', seed: 1, regCat: 'building' },
    { cat: 'house_shop', file: 'buildings/HouseShop_s2.glb', seed: 2, regCat: 'building' },
    { cat: 'road_sidewalk', file: 'buildings/RoadSidewalk_s3.glb', seed: 3, regCat: 'building' },
    { cat: 'door_window', file: 'buildings/DoorWindow_s4.glb', seed: 4, regCat: 'building' },
    { cat: 'modular_interior', file: 'buildings/ModularInterior_s5.glb', seed: 5, regCat: 'building' },
    { cat: 'streetlight', file: 'props/Streetlight_s10.glb', seed: 10, regCat: 'prop' },
    { cat: 'traffic_sign', file: 'props/TrafficSign_s11.glb', seed: 11, regCat: 'prop' },
    { cat: 'tropical_vegetation', file: 'props/TropicalPalm_s12.glb', seed: 12, regCat: 'prop' },
    { cat: 'rock', file: 'props/VolcanicRock_s13.glb', seed: 13, regCat: 'prop' },
    { cat: 'env_prop', file: 'props/SupplyCrate_s14.glb', seed: 14, regCat: 'prop' },
  ];

  for (const spec of procSpecs) {
    const outGlb = path.join(FACTORY_DIR, spec.file);
    run(
      BLENDER,
      [
        '--background',
        '--python',
        path.join(__dirname, 'blender_generators.py'),
        '--',
        spec.cat,
        outGlb,
        '--seed',
        String(spec.seed),
      ],
      `Blender Procedural: ${spec.cat} (seed=${spec.seed})`
    );
    const meta = JSON.parse(fs.readFileSync(outGlb.replace(/\.glb$/, '.meta.json'), 'utf8'));
    const baseName = path.basename(spec.file, '.glb');
    manifestEntries.push({
      id: `factory_${spec.regCat}_${baseName.toLowerCase()}`,
      name: baseName,
      category: spec.regCat,
      resPath: `res://assets/factory/${spec.file}`,
      source: meta.source,
      license: meta.license,
      importStatus: 'imported_ok',
      triangleCount: meta.triangleCount,
      textureResolution: 'procedural_pbr',
      animations: [],
      collision: meta.collision,
      qualityRating: meta.qualityRating,
      replacementStatus: meta.replacementStatus,
    });
  }

  // 4. Generate & FFmpeg-normalize 5 Game-Ready OGG Sound Effects
  run(
    process.execPath,
    [path.join(__dirname, 'audio_pipeline.mjs'), 'generate-pack'],
    'Audio Pipeline: 5 FFmpeg-normalized OGG Vorbis SFX'
  );
  const audioDir = path.join(FACTORY_DIR, 'audio');
  for (const f of fs.readdirSync(audioDir).filter((n) => n.endsWith('.audio.json')).sort()) {
    const am = JSON.parse(fs.readFileSync(path.join(audioDir, f), 'utf8'));
    const base = f.replace(/\.audio\.json$/, '');
    manifestEntries.push({
      id: `factory_audio_${base}`,
      name: base,
      category: 'audio',
      resPath: am.resPath,
      source: am.source,
      license: am.license,
      importStatus: 'imported_ok',
      triangleCount: 0,
      textureResolution: `${am.sampleRate}Hz / ${am.durationSec}s`,
      animations: [],
      collision: 'n/a',
      qualityRating: am.qualityRating,
      replacementStatus: 'PRODUCTION_AUDIO',
    });
  }

  // 5. Run Godot 4.8 --headless --import to validate & generate .import files for all new assets
  run(GODOT, ['--headless', '--path', PROJECT_DIR, '--import'], 'Godot 4.8 Headless Asset Import');

  // Verify every generated asset has a corresponding .import file
  for (const entry of manifestEntries) {
    const rel = entry.resPath.replace(/^res:\/\//, '');
    const full = path.join(PROJECT_DIR, rel);
    const hasImport = fs.existsSync(full + '.import');
    entry.importStatus = fs.existsSync(full) && hasImport ? 'imported_ok' : 'import_missing';
  }

  // 6. Write ASSET_MANIFEST.json and merge into ASSET_REGISTRY.json
  const manifest = {
    generatedAt: new Date().toISOString(),
    factoryVersion: '1.0',
    counts: {
      characters: manifestEntries.filter((e) => e.category === 'character').length,
      vehicles: manifestEntries.filter((e) => e.category === 'vehicle').length,
      buildings: manifestEntries.filter((e) => e.category === 'building').length,
      props: manifestEntries.filter((e) => e.category === 'prop').length,
      materials: manifestEntries.filter((e) => e.category === 'material').length,
      audio: manifestEntries.filter((e) => e.category === 'audio').length,
      total: manifestEntries.length,
    },
    assets: manifestEntries,
  };
  fs.writeFileSync(path.join(PROJECT_DIR, 'ASSET_MANIFEST.json'), JSON.stringify(manifest, null, 2));

  // Merge into ASSET_REGISTRY.json (preserving original 23 Phase 0 entries without duplicates)
  const regPath = path.join(PROJECT_DIR, 'ASSET_REGISTRY.json');
  const reg = JSON.parse(fs.readFileSync(regPath, 'utf8'));
  const existingById = new Map((reg.assets || []).map((a) => [a.id, a]));
  for (const e of manifestEntries) {
    existingById.set(e.id, e);
  }
  reg.assets = Array.from(existingById.values());
  reg.totalAssets = reg.assets.length;
  reg.importedCount = reg.assets.filter((a) => a.importStatus === 'imported_ok').length;
  reg.updatedAt = new Date().toISOString();
  fs.writeFileSync(regPath, JSON.stringify(reg, null, 2));

  console.log('\n=== ASSET FACTORY BUILD COMPLETE ===');
  console.log(JSON.stringify(manifest.counts, null, 2));
  console.log(`ASSET_REGISTRY.json now tracks ${reg.totalAssets} assets (${reg.importedCount} imported_ok).`);
}

main().catch((err) => {
  console.error('FACTORY_BUILD_FAILED:', err.message);
  process.exit(1);
});
