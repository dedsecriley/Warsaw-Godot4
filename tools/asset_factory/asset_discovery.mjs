#!/usr/bin/env node
/**
 * Warsaw Autonomous Asset Discovery, Caching, Deduplication & Download CLI
 * Usage:
 *   node WarsawGodot4/tools/asset_factory/asset_discovery.mjs check-providers
 *   node WarsawGodot4/tools/asset_factory/asset_discovery.mjs search polyhaven asphalt textures 5
 *   node WarsawGodot4/tools/asset_factory/asset_discovery.mjs fetch-material polyhaven <assetId> <outDir> [1k]
 */

import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { PROVIDERS } from './providers.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = path.resolve(__dirname, '..', '..');
const CACHE_DIR = path.join(PROJECT_DIR, '.asset_cache');
const HASH_INDEX_PATH = path.join(CACHE_DIR, 'sha256_index.json');

function ensureCache() {
  fs.mkdirSync(CACHE_DIR, { recursive: true });
  if (!fs.existsSync(HASH_INDEX_PATH)) {
    fs.writeFileSync(HASH_INDEX_PATH, JSON.stringify({}, null, 2));
  }
}

function sha256File(filePath) {
  const hash = crypto.createHash('sha256');
  hash.update(fs.readFileSync(filePath));
  return hash.digest('hex');
}

function loadHashIndex() {
  ensureCache();
  try {
    return JSON.parse(fs.readFileSync(HASH_INDEX_PATH, 'utf8'));
  } catch {
    return {};
  }
}

function saveHashIndex(idx) {
  ensureCache();
  fs.writeFileSync(HASH_INDEX_PATH, JSON.stringify(idx, null, 2));
}

async function downloadVerified(url, destPath) {
  ensureCache();
  const res = await fetch(url, { headers: { 'User-Agent': 'WarsawAssetFactory/1.0' } });
  if (!res.ok) throw new Error(`Download failed (${res.status}): ${url}`);
  const buf = Buffer.from(await res.arrayBuffer());
  if (buf.length < 64) throw new Error(`Downloaded file suspiciously small (${buf.length} bytes): ${url}`);

  fs.mkdirSync(path.dirname(destPath), { recursive: true });
  fs.writeFileSync(destPath, buf);

  const digest = sha256File(destPath);
  const index = loadHashIndex();
  const duplicateOf = index[digest] && index[digest] !== destPath ? index[digest] : null;
  if (!index[digest]) {
    index[digest] = path.relative(PROJECT_DIR, destPath).replace(/\\/g, '/');
    saveHashIndex(index);
  }
  return { bytes: buf.length, sha256: digest, duplicateOf };
}

async function checkProviders() {
  const report = [];
  for (const [id, p] of Object.entries(PROVIDERS)) {
    if (typeof p.search === 'function') {
      try {
        const res = await p.search('stone', p.supportedTypes[0], 1);
        if (res && res.status === 'API_KEY_REQUIRED') {
          report.push({ provider: id, status: 'API_KEY_REQUIRED', detail: res.message });
        } else {
          report.push({ provider: id, status: 'ONLINE', sampleCount: Array.isArray(res) ? res.length : 0 });
        }
      } catch (err) {
        report.push({ provider: id, status: 'UNREACHABLE', error: String(err.message || err) });
      }
    } else {
      report.push({ provider: id, status: 'CATALOG_ONLY', detail: p.note });
    }
  }
  console.log(JSON.stringify(report, null, 2));
}

async function fetchPolyHavenMaterial(assetId, outDir, resolution = '1k') {
  const p = PROVIDERS.polyhaven;
  const maps = await p.getDownloadUrls(assetId, resolution);
  const downloaded = {};
  for (const [mapKey, info] of Object.entries(maps)) {
    if (!info?.url || mapKey === 'gltf') continue;
    const fname = `${assetId}_${mapKey}${info.ext}`;
    const dest = path.join(outDir, fname);
    const meta = await downloadVerified(info.url, dest);
    downloaded[mapKey] = {
      resPath: 'res://' + path.relative(PROJECT_DIR, dest).replace(/\\/g, '/'),
      bytes: meta.bytes,
      sha256: meta.sha256,
    };
  }
  if (Object.keys(downloaded).length === 0) {
    throw new Error(`No PBR texture maps found for Poly Haven asset: ${assetId}`);
  }
  const matMeta = {
    id: `mat_${assetId}`,
    assetId,
    provider: 'polyhaven',
    license: 'CC0-1.0',
    sourceUrl: `https://polyhaven.com/a/${assetId}`,
    resolution,
    maps: downloaded,
  };
  fs.writeFileSync(path.join(outDir, `${assetId}.material.json`), JSON.stringify(matMeta, null, 2));
  console.log(JSON.stringify(matMeta, null, 2));
}

async function main() {
  const [cmd, ...args] = process.argv.slice(2);
  if (cmd === 'check-providers') {
    await checkProviders();
  } else if (cmd === 'search') {
    const [provId, query, type, limitStr] = args;
    const p = PROVIDERS[provId];
    if (!p || typeof p.search !== 'function') throw new Error(`Unknown searchable provider: ${provId}`);
    const results = await p.search(query || '', type || p.supportedTypes[0], Number(limitStr || 5));
    console.log(JSON.stringify(results, null, 2));
  } else if (cmd === 'fetch-material') {
    const [provId, assetId, outRel, resolution] = args;
    if (provId !== 'polyhaven') throw new Error(`fetch-material currently supports polyhaven (got ${provId})`);
    const outDir = path.resolve(PROJECT_DIR, outRel || `assets/factory/materials/${assetId}`);
    await fetchPolyHavenMaterial(assetId, outDir, resolution || '1k');
  } else {
    console.log('Usage: asset_discovery.mjs <check-providers|search|fetch-material> ...');
  }
}

main().catch((err) => {
  console.error('ASSET_DISCOVERY_ERROR:', err.message);
  process.exit(1);
});
