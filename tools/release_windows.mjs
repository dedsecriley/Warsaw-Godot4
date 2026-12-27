#!/usr/bin/env node
/**
 * Warsaw (Godot 4.8) — Automated Windows 64-bit Export, Smoke Test, Zip & GitHub Release CLI
 * Usage:
 *   node WarsawGodot4/tools/release_windows.mjs [version_tag] [--publish]
 * Example:
 *   node WarsawGodot4/tools/release_windows.mjs v0.1.0 --publish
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

const VERSION = process.argv[2] && !process.argv[2].startsWith('--') ? process.argv[2] : 'v0.1.0';
const SHOULD_PUBLISH = process.argv.includes('--publish');
const OUT_DIR = path.join(PROJECT_DIR, 'builds', 'Warsaw-Windows');
const OUT_EXE = path.join(OUT_DIR, 'Warsaw.exe');
const ZIP_PATH = path.join(PROJECT_DIR, 'builds', `Warsaw-Godot4-Win64-${VERSION}.zip`);

function run(cmd, args, label) {
  console.log(`\n>>> ${label}`);
  const res = spawnSync(cmd, args, {
    encoding: 'utf8',
    timeout: 180000,
    shell: process.platform === 'win32' && cmd === 'gh',
  });
  if (res.stdout) process.stdout.write(res.stdout);
  if (res.stderr) process.stderr.write(res.stderr);
  if (res.error) throw res.error;
  if (res.status !== 0) throw new Error(`${label} exited with code ${res.status}`);
}

function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  // 1. Export standalone Windows 64-bit release executable (embedded PCK)
  run(
    GODOT_CONSOLE,
    ['--headless', '--path', PROJECT_DIR, '--export-release', 'Windows Desktop', OUT_EXE],
    `Exporting Windows 64-bit Release -> ${OUT_EXE}`
  );

  if (!fs.existsSync(OUT_EXE)) {
    throw new Error(`Expected exported binary not found: ${OUT_EXE}`);
  }
  const mb = (fs.statSync(OUT_EXE).size / (1024 * 1024)).toFixed(1);
  console.log(`EXPORT_OK: ${OUT_EXE} (${mb} MB)`);

  // 2. Smoke-test exported standalone executable (30 frames headless)
  run(OUT_EXE, ['--headless', '--quit-after', '30'], 'Smoke-testing exported Warsaw.exe (30 frames)');

  // Allow Windows Defender / OS file handle on newly executed .exe to release cleanly
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 2000);

  // 3. Zip build folder cleanly using Windows built-in tar.exe
  if (fs.existsSync(ZIP_PATH)) fs.unlinkSync(ZIP_PATH);
  run(
    'tar.exe',
    ['-a', '-c', '-f', ZIP_PATH, '-C', OUT_DIR, '.'],
    `Creating release archive -> ${ZIP_PATH}`
  );
  const zipMb = (fs.statSync(ZIP_PATH).size / (1024 * 1024)).toFixed(1);
  console.log(`ARCHIVE_OK: ${ZIP_PATH} (${zipMb} MB)`);

  // 4. Optional GitHub Release publication on dedsecriley/Warsaw-Godot4
  if (SHOULD_PUBLISH) {
    run(
      'gh',
      [
        'release',
        'create',
        VERSION,
        ZIP_PATH,
        '--repo',
        'dedsecriley/Warsaw-Godot4',
        '--title',
        `Warsaw Godot 4.8 — ${VERSION}`,
        '--notes',
        `Standalone Windows 64-bit playable build of Warsaw (Puerto Solis) running on Godot 4.8 Forward+ and Jolt Physics.\n\n### How to Play\n1. Download \`Warsaw-Godot4-Win64-${VERSION}.zip\`\n2. Extract and run \`Warsaw.exe\` (no Godot installation required).\n3. Press \`H\` for controls/settings, \`F3\` for Dev Diagnostics, \`F4\` for the Asset Browser.`,
      ],
      `Publishing GitHub Release ${VERSION} to dedsecriley/Warsaw-Godot4`
    );
  }
}

main();
