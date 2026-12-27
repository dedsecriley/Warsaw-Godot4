#!/usr/bin/env node
/**
 * Warsaw Autonomous Studio Pipeline Verifier
 * Runs asset registry checks, Godot 4.8 headless unit tests, Jolt Physics soak benchmark,
 * and 30-frame smoke launch. Exits non-zero on any script error, assertion failure, or leak.
 */

import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = path.resolve(__dirname, '..');
const GODOT_CONSOLE =
  process.env.WARSAW_GODOT_BIN ||
  'C:\\Users\\comet\\Downloads\\Godot_v4.8-stable_win64.exe\\Godot_v4.8-stable_win64_console.exe';

function fail(msg) {
  console.error(`\n[PIPELINE FAIL] ${msg}`);
  process.exit(1);
}

function runGodot(label, args) {
  console.log(`\n--- ${label} ---`);
  const res = spawnSync(GODOT_CONSOLE, ['--headless', '--path', PROJECT_DIR, ...args], {
    encoding: 'utf8',
    timeout: 60000,
  });
  const combined = `${res.stdout || ''}\n${res.stderr || ''}`.trim();
  if (combined) console.log(combined);

  if (res.error) fail(`${label} spawn error: ${res.error.message}`);
  if (res.status !== 0) fail(`${label} exited with code ${res.status}`);
  if (/SCRIPT ERROR:|Parse Error:|ERROR:|ObjectDB instances leaked/i.test(combined)) {
    fail(`${label} emitted engine/script errors or memory leaks.`);
  }
}

// 1. Validate ASSET_REGISTRY.json & TEMPORARY_ASSETS.md exist
const registryPath = path.join(PROJECT_DIR, 'ASSET_REGISTRY.json');
const tempAssetsPath = path.join(PROJECT_DIR, 'TEMPORARY_ASSETS.md');
if (!fs.existsSync(registryPath)) fail('Missing ASSET_REGISTRY.json');
if (!fs.existsSync(tempAssetsPath)) fail('Missing TEMPORARY_ASSETS.md');

const registry = JSON.parse(fs.readFileSync(registryPath, 'utf8'));
const assets = Array.isArray(registry.assets) ? registry.assets : [];
for (const a of assets) {
  const rel = String(a.resPath || '').replace(/^res:\/\//, '');
  const full = path.join(PROJECT_DIR, rel);
  if (!fs.existsSync(full)) fail(`Registered asset missing on disk: ${a.resPath}`);
  if (a.importStatus !== 'imported_ok') fail(`Asset not imported_ok: ${a.id}`);
}
console.log(`PASS [Registry]: ${assets.length} registered assets exist & imported_ok.`);

// 2. Verify Godot binary is reachable
if (!fs.existsSync(GODOT_CONSOLE)) {
  fail(`Godot 4.8 console binary not found at ${GODOT_CONSOLE}`);
}

// 3. Run Godot automated unit tests, Jolt soak benchmark, and 30-frame smoke launch
runGodot('Godot 4.8 Automated Unit & Integration Tests', ['--script', 'res://scripts/tests/run_godot_tests.gd']);
runGodot('Godot 4.8 Jolt Physics 180-Frame Soak Benchmark', ['--script', 'res://scripts/tests/run_soak_test.gd']);
runGodot('Godot 4.8 Main.tscn 30-Frame Smoke Launch', ['--quit-after', '30']);

console.log('\n=== WARSAW AUTONOMOUS PIPELINE VERIFICATION: ALL CHECKS PASSED (0 ERRORS, 0 LEAKS) ===');
