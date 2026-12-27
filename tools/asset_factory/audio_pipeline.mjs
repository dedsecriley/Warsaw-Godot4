#!/usr/bin/env node
/**
 * Warsaw Autonomous Audio Pipeline (Node DSP + FFmpeg 9.1)
 * Synthesizes procedural WAV sources or processes existing WAV/MP3/FLAC files,
 * trims silence, loudness-normalizes via FFmpeg loudnorm, converts to OGG Vorbis
 * (44.1 kHz), probes stream info via ffprobe, and writes .audio.json metadata.
 *
 * Usage:
 *   node WarsawGodot4/tools/asset_factory/audio_pipeline.mjs generate-pack
 *   node WarsawGodot4/tools/asset_factory/audio_pipeline.mjs process <input_file> <output_ogg> <category>
 */

import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_DIR = path.resolve(__dirname, '..', '..');
const OUT_AUDIO_DIR = path.join(PROJECT_DIR, 'assets', 'factory', 'audio');

function findFFmpegBinary(binName) {
  // Check PATH first, then WinGet Links, then WinGet Packages\Gyan.FFmpeg*
  const direct = spawnSync(binName, ['-version'], { encoding: 'utf8' });
  if (direct.status === 0) return binName;
  const localApp = process.env.LOCALAPPDATA || '';
  const linksBin = path.join(localApp, 'Microsoft', 'WinGet', 'Links', `${binName}.exe`);
  if (fs.existsSync(linksBin)) return linksBin;
  const pkgRoot = path.join(localApp, 'Microsoft', 'WinGet', 'Packages');
  if (fs.existsSync(pkgRoot)) {
    for (const dir of fs.readdirSync(pkgRoot)) {
      if (!dir.startsWith('Gyan.FFmpeg')) continue;
      const base = path.join(pkgRoot, dir);
      for (const sub of fs.readdirSync(base)) {
        const candidate = path.join(base, sub, 'bin', `${binName}.exe`);
        if (fs.existsSync(candidate)) return candidate;
      }
    }
  }
  throw new Error(`${binName} not found on PATH or WinGet Packages.`);
}

function writeWav(filePath, samples, sampleRate = 44100) {
  const numSamples = samples.length;
  const buffer = Buffer.alloc(44 + numSamples * 2);
  buffer.write('RIFF', 0);
  buffer.writeUInt32LE(36 + numSamples * 2, 4);
  buffer.write('WAVE', 8);
  buffer.write('fmt ', 12);
  buffer.writeUInt32LE(16, 16);
  buffer.writeUInt16LE(1, 20); // PCM
  buffer.writeUInt16LE(1, 22); // Mono
  buffer.writeUInt32LE(sampleRate, 24);
  buffer.writeUInt32LE(sampleRate * 2, 28);
  buffer.writeUInt16LE(2, 32);
  buffer.writeUInt16LE(16, 34);
  buffer.write('data', 36);
  buffer.writeUInt32LE(numSamples * 2, 40);
  for (let i = 0; i < numSamples; i++) {
    const s = Math.max(-1, Math.min(1, samples[i]));
    buffer.writeInt16LE(Math.round(s * 32767), 44 + i * 2);
  }
  fs.writeFileSync(filePath, buffer);
}

function synthesizeClip(kind, sampleRate = 44100) {
  let seed = 1337;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0;
    return (seed / 0xffffffff) * 2 - 1;
  };

  if (kind === 'tropical_rain_loop') {
    const len = sampleRate * 3;
    const out = new Float32Array(len);
    let lp = 0;
    for (let i = 0; i < len; i++) {
      const n = rand();
      lp = lp * 0.82 + n * 0.18;
      const drop = (i % 1900 < 20) ? rand() * 0.35 : 0;
      out[i] = (lp * 0.55 + n * 0.15 + drop) * 0.6;
    }
    return out;
  }
  if (kind === 'ocean_surf_ambient') {
    const len = sampleRate * 4;
    const out = new Float32Array(len);
    let lp = 0;
    for (let i = 0; i < len; i++) {
      const t = i / sampleRate;
      const waveEnv = 0.25 + 0.75 * Math.pow(0.5 - 0.5 * Math.cos((t / 4.0) * Math.PI * 2), 1.4);
      lp = lp * 0.92 + rand() * 0.08;
      out[i] = lp * waveEnv * 0.9;
    }
    return out;
  }
  if (kind === 'punch_impact_heavy') {
    const len = Math.floor(sampleRate * 0.42);
    const out = new Float32Array(len);
    for (let i = 0; i < len; i++) {
      const t = i / sampleRate;
      const env = Math.exp(-t * 14.0);
      const thud = Math.sin(2 * Math.PI * (125 * Math.exp(-t * 7.0)) * t);
      const snap = rand() * Math.exp(-t * 38.0) * 0.65;
      out[i] = (thud * 0.8 + snap) * env;
    }
    return out;
  }
  if (kind === 'engine_idle_sedan') {
    const len = sampleRate * 2;
    const out = new Float32Array(len);
    for (let i = 0; i < len; i++) {
      const t = i / sampleRate;
      const base = Math.sin(2 * Math.PI * 48 * t) * 0.45 + Math.sin(2 * Math.PI * 96 * t) * 0.28 + Math.sin(2 * Math.PI * 144 * t) * 0.12;
      const rumble = (0.85 + 0.15 * Math.sin(2 * Math.PI * 12 * t));
      out[i] = (base + rand() * 0.05) * rumble * 0.65;
    }
    return out;
  }
  // ui_checkpoint_chime
  const len = Math.floor(sampleRate * 0.75);
  const out = new Float32Array(len);
  for (let i = 0; i < len; i++) {
    const t = i / sampleRate;
    const env = Math.exp(-t * 4.5);
    const f1 = Math.sin(2 * Math.PI * 523.25 * t);
    const f2 = t > 0.12 ? Math.sin(2 * Math.PI * 659.25 * (t - 0.12)) * Math.exp(-(t - 0.12) * 4.5) : 0;
    const f3 = t > 0.24 ? Math.sin(2 * Math.PI * 783.99 * (t - 0.24)) * Math.exp(-(t - 0.24) * 4.5) : 0;
    out[i] = (f1 * env + f2 + f3) * 0.35;
  }
  return out;
}

function processWithFFmpeg(inputPath, outputOgg, category, isLoop = false) {
  const ffmpeg = findFFmpegBinary('ffmpeg');
  const ffprobe = findFFmpegBinary('ffprobe');
  fs.mkdirSync(path.dirname(outputOgg), { recursive: true });

  // Trim silence for one-shots, loudness-normalize to -16 LUFS, export OGG Vorbis 44.1 kHz
  const filters = isLoop
    ? 'loudnorm=I=-18:TP=-1.5:LRA=9'
    : 'silenceremove=start_periods=1:start_silence=0.02:start_threshold=-55dB,loudnorm=I=-16:TP=-1.5:LRA=9';

  const res = spawnSync(
    ffmpeg,
    ['-y', '-i', inputPath, '-af', filters, '-ar', '44100', '-c:a', 'libvorbis', '-q:a', '5', outputOgg],
    { encoding: 'utf8' }
  );
  if (res.status !== 0) {
    throw new Error(`ffmpeg failed: ${res.stderr}`);
  }

  const probe = spawnSync(
    ffprobe,
    ['-v', 'error', '-show_entries', 'format=duration:stream=sample_rate,channels,codec_name', '-of', 'json', outputOgg],
    { encoding: 'utf8' }
  );
  const info = probe.status === 0 ? JSON.parse(probe.stdout) : {};
  const stream = (info.streams || [])[0] || {};
  const meta = {
    resPath: 'res://' + path.relative(PROJECT_DIR, outputOgg).replace(/\\/g, '/'),
    category,
    license: 'CC0-1.0 (Procedural Studio Audio)',
    source: 'Warsaw Audio Pipeline (Node DSP + FFmpeg 9.1)',
    codec: stream.codec_name || 'vorbis',
    sampleRate: Number(stream.sample_rate || 44100),
    channels: Number(stream.channels || 1),
    durationSec: Number(Number(info.format?.duration || 0).toFixed(3)),
    normalized: true,
    loopable: isLoop,
    qualityRating: 'procedural_studio_sfx',
  };
  fs.writeFileSync(outputOgg.replace(/\.ogg$/i, '.audio.json'), JSON.stringify(meta, null, 2));
  return meta;
}

function main() {
  const [cmd, ...args] = process.argv.slice(2);
  if (cmd === 'generate-pack') {
    fs.mkdirSync(OUT_AUDIO_DIR, { recursive: true });
    const specs = [
      { id: 'tropical_rain_loop', category: 'audio_environment', loop: true },
      { id: 'ocean_surf_ambient', category: 'audio_environment', loop: true },
      { id: 'punch_impact_heavy', category: 'audio_combat', loop: false },
      { id: 'engine_idle_sedan', category: 'audio_vehicle', loop: true },
      { id: 'ui_checkpoint_chime', category: 'audio_ui', loop: false },
    ];
    const results = [];
    for (const spec of specs) {
      const tmpWav = path.join(os.tmpdir(), `warsaw_${spec.id}.wav`);
      writeWav(tmpWav, synthesizeClip(spec.id));
      const outOgg = path.join(OUT_AUDIO_DIR, `${spec.id}.ogg`);
      results.push(processWithFFmpeg(tmpWav, outOgg, spec.category, spec.loop));
      try { fs.unlinkSync(tmpWav); } catch {}
    }
    console.log(JSON.stringify(results, null, 2));
  } else if (cmd === 'process') {
    const [inFile, outOgg, category] = args;
    const meta = processWithFFmpeg(path.resolve(inFile), path.resolve(outOgg), category || 'audio_sfx', false);
    console.log(JSON.stringify(meta, null, 2));
  } else {
    console.log('Usage: audio_pipeline.mjs <generate-pack|process>');
  }
}

main();
