const https = require('https');
const fs = require('fs');
const path = require('path');
const API_KEY = process.env.ELEVENLABS_API_KEY;
if (!API_KEY) { console.error('ELEVENLABS_API_KEY env var not set. Use: ELEVENLABS_API_KEY=sk_... node generate_pp_sfx.js'); process.exit(1); }
const SFX_DIR = path.join('C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle', 'assets', 'sfx');
const SOUNDS = [
  ['shoot_pp_click',  'single sharp dry mechanical laser pointer click, brief button snap, minimal', 0.5],
  ['shoot_pp_burst',  'triple rapid electronic data shots burst, quick succession digital weapon fire, staccato', 0.8],
  ['shoot_pp_pierce', 'massive sustained piercing energy beam laser zap, powerful high-pitched ray slicing through', 1.2],
  ['shoot_pp_glitch', 'aggressive digital glitch freeze distortion, corrupted corporate system crash, freezing noise burst', 1.0],
  ['shoot_pp_wumm',   'extremely deep bass explosion WUMM detonation, subwoofer shaking massive impact, low frequency boom', 1.5],
];
function generate(name, prompt, duration) {
  return new Promise((resolve) => {
    const body = JSON.stringify({ text: prompt, duration_seconds: duration, prompt_influence: 0.45 });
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
          console.log('OK ' + name + ' (' + (buf.length/1024).toFixed(1) + ' KB)');
        } else {
          console.error('FAIL ' + name + ' HTTP ' + res.statusCode + ': ' + buf.toString().substring(0, 100));
        }
        resolve();
      });
    });
    req.on('error', e => { console.error('ERR ' + name + ' ' + e.message); resolve(); });
    req.write(body); req.end();
    req.setTimeout(30000, () => { req.destroy(); console.error('TIMEOUT ' + name); resolve(); });
  });
}
(async () => {
  for (const [name, prompt, dur] of SOUNDS) {
    await generate(name, prompt, dur);
    await new Promise(r => setTimeout(r, 500));
  }
  console.log('Done.');
})();
