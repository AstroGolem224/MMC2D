// node generate_pickup_sfx.js
const https = require('https');
const fs = require('fs');
const path = require('path');

const API_KEY = process.env.ELEVENLABS_API_KEY;
if (!API_KEY) { console.error('ELEVENLABS_API_KEY env var not set. Use: ELEVENLABS_API_KEY=sk_... node generate_pickup_sfx.js'); process.exit(1); }
const SFX_DIR = path.join(__dirname, 'assets', 'sfx');

const SOUNDS = [
  ['pickup_health',  'angelic choir ahh vocal, soft heavenly reverb, quiet ethereal heal, holy light, gentle and hallend', 2.0],
  ['crystal_subtle', 'bright magical crystal chime sparkle, pleasant glass tinkle, gentle xylophone pickup, cheerful collectible gem', 0.8],
];

function generate(name, prompt, duration) {
  return new Promise((resolve) => {
    const body = JSON.stringify({ text: prompt, duration_seconds: duration, prompt_influence: 0.5 });
    const req = https.request({
      hostname: 'api.elevenlabs.io', path: '/v1/sound-generation', method: 'POST',
      headers: { 'xi-api-key': API_KEY, 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(body) }
    }, (res) => {
      const chunks = [];
      res.on('data', d => chunks.push(d));
      res.on('end', () => {
        const buf = Buffer.concat(chunks);
        if (res.statusCode === 200) {
          fs.writeFileSync(path.join(SFX_DIR, name + '.mp3'), buf);
          console.log(`✓  ${name}  (${(buf.length / 1024).toFixed(1)} KB)`);
        } else {
          console.error(`✗  ${name}  HTTP ${res.statusCode}: ${buf.toString().substring(0, 120)}`);
        }
        resolve();
      });
    });
    req.on('error', e => { console.error(`✗  ${name}  ${e.message}`); resolve(); });
    req.write(body);
    req.end();
  });
}

(async () => {
  for (const [name, prompt, dur] of SOUNDS) {
    await generate(name, prompt, dur);
    await new Promise(r => setTimeout(r, 400));
  }
  console.log('Done.');
})();
