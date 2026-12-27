/**
 * Configurable Public Asset Providers for the Warsaw Autonomous Asset Factory.
 * Only uses official public REST APIs or permitted public catalog interfaces.
 * Never bypasses authentication, paywalls, or licensing restrictions.
 */

export const PROVIDERS = {
  polyhaven: {
    id: 'polyhaven',
    name: 'Poly Haven',
    license: 'CC0-1.0',
    attributionRequired: false,
    apiBase: 'https://api.polyhaven.com',
    requiresApiKey: false,
    supportedTypes: ['textures', 'models', 'hdris'],
    async search(query, type = 'textures', limit = 10) {
      const url = `${this.apiBase}/assets?t=${encodeURIComponent(type)}`;
      const res = await fetch(url, { headers: { 'User-Agent': 'WarsawAssetFactory/1.0' } });
      if (!res.ok) throw new Error(`Poly Haven HTTP ${res.status}`);
      const data = await res.json();
      const q = (query || '').toLowerCase();
      const matches = [];
      for (const [id, info] of Object.entries(data)) {
        const hay = `${id} ${info.name || ''} ${(info.tags || []).join(' ')} ${(info.categories || []).join(' ')}`.toLowerCase();
        if (!q || hay.includes(q)) {
          matches.push({
            id,
            provider: 'polyhaven',
            name: info.name || id,
            type,
            license: 'CC0-1.0',
            author: Object.keys(info.authors || {}).join(', ') || 'Poly Haven',
            sourceUrl: `https://polyhaven.com/a/${id}`,
            tags: info.tags || [],
          });
          if (matches.length >= limit) break;
        }
      }
      return matches;
    },
    async getDownloadUrls(assetId, resolution = '1k') {
      const url = `${this.apiBase}/files/${encodeURIComponent(assetId)}`;
      const res = await fetch(url, { headers: { 'User-Agent': 'WarsawAssetFactory/1.0' } });
      if (!res.ok) throw new Error(`Poly Haven files HTTP ${res.status}`);
      const files = await res.json();
      const out = {};
      for (const mapKey of ['Diffuse', 'nor_gl', 'Rough', 'arm', 'AO']) {
        const entry = files[mapKey]?.[resolution];
        if (entry?.jpg?.url) out[mapKey] = { url: entry.jpg.url, ext: '.jpg', md5: entry.jpg.md5 || null };
        else if (entry?.png?.url) out[mapKey] = { url: entry.png.url, ext: '.png', md5: entry.png.md5 || null };
      }
      if (files.gltf?.[resolution]?.gltf?.url) {
        out.gltf = { url: files.gltf[resolution].gltf.url, ext: '.gltf' };
      }
      return out;
    },
  },

  ambientcg: {
    id: 'ambientcg',
    name: 'ambientCG',
    license: 'CC0-1.0',
    attributionRequired: false,
    apiBase: 'https://ambientcg.com/api/v2/full_json',
    requiresApiKey: false,
    supportedTypes: ['Material', '3DModel', 'HDRI'],
    async search(query, type = 'Material', limit = 10) {
      const url = `${this.apiBase}?q=${encodeURIComponent(query || '')}&type=${encodeURIComponent(type)}&limit=${limit}&include=downloadData`;
      const res = await fetch(url, { headers: { 'User-Agent': 'WarsawAssetFactory/1.0' } });
      if (!res.ok) throw new Error(`ambientCG HTTP ${res.status}`);
      const data = await res.json();
      return (data.foundAssets || []).map((a) => ({
        id: a.assetId,
        provider: 'ambientcg',
        name: a.displayName || a.assetId,
        type,
        license: 'CC0-1.0',
        author: 'ambientCG',
        sourceUrl: a.shortLink || `https://ambientcg.com/view?id=${a.assetId}`,
        tags: a.tags || [],
        downloadFolders: a.downloadFolders || {},
      }));
    },
  },

  freesound: {
    id: 'freesound',
    name: 'Freesound',
    license: 'CC0 / CC-BY (per asset)',
    attributionRequired: true,
    apiBase: 'https://freesound.org/apiv2',
    requiresApiKey: true,
    supportedTypes: ['audio'],
    async search(query, _type = 'audio', limit = 10) {
      const token = process.env.FREESOUND_API_KEY || '';
      if (!token) {
        return {
          status: 'API_KEY_REQUIRED',
          provider: 'freesound',
          message: 'Set FREESOUND_API_KEY to query Freesound APIv2; falling back to local procedural/CC0 audio.',
          results: [],
        };
      }
      const url = `${this.apiBase}/search/text/?query=${encodeURIComponent(query)}&filter=license:"Creative Commons 0"&page_size=${limit}&fields=id,name,license,username,url,previews`;
      const res = await fetch(url, { headers: { Authorization: `Token ${token}` } });
      if (!res.ok) throw new Error(`Freesound HTTP ${res.status}`);
      const data = await res.json();
      return (data.results || []).map((r) => ({
        id: String(r.id),
        provider: 'freesound',
        name: r.name,
        type: 'audio',
        license: r.license,
        author: r.username,
        sourceUrl: r.url,
        previewUrl: r.previews?.['preview-hq-ogg'] || r.previews?.['preview-lq-ogg'] || null,
      }));
    },
  },

  kenney: {
    id: 'kenney',
    name: 'Kenney Assets',
    license: 'CC0-1.0',
    attributionRequired: false,
    catalogUrl: 'https://kenney.nl/assets',
    requiresApiKey: false,
    supportedTypes: ['3d', 'audio', 'textures'],
    note: 'Curated public CC0 packs (no JSON search API; direct pack URLs or local repo cache used).',
  },

  quaternius: {
    id: 'quaternius',
    name: 'Quaternius',
    license: 'CC0-1.0',
    attributionRequired: false,
    catalogUrl: 'https://quaternius.com/index.html',
    requiresApiKey: false,
    supportedTypes: ['characters', 'vehicles', 'props'],
    note: 'Curated public CC0 packs (already reused in WarsawGodot4/assets/characters, vehicles, furniture).',
  },

  opengameart: {
    id: 'opengameart',
    name: 'OpenGameArt',
    license: 'CC0 / CC-BY (per asset)',
    attributionRequired: true,
    catalogUrl: 'https://opengameart.org',
    requiresApiKey: false,
    supportedTypes: ['3d', 'audio', 'textures'],
    note: 'HTML catalog only (no official REST API); verify individual asset license before import.',
  },
};
