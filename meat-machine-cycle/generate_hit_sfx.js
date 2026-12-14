// node generate_hit_sfx.js — Charakter-spezifische Hit/Pain-SFX
const https = require('https');
const fs    = require('fs');
const path  = require('path');

const API_KEY = process.env.ELEVENLABS_API_KEY;
if (!API_KEY) { console.error('ELEVENLABS_API_KEY env var not set. Use: ELEVENLABS_API_KEY=sk_... node generate_hit_sfx.js'); process.exit(1); }
const SFX_DIR = path.join(__dirname, 'assets', 'sfx');

const SOUNDS = [
  // Klaus — mittlerer Altersmann, Büroarbeiter
  ['hit_player_klaus',    'middle-aged German man short pain grunt, surprised "Au!", typical office worker hurt vocalization', 0.6],
  // Roxy — junge Punk-Frau, aggressiv
  ['hit_player_roxy',     'young woman sharp aggressive pain yelp, punk female hurt sound, quick "Ow!"', 0.5],
  // Unit 404 — Android/Roboter
  ['hit_player_unit_404', 'android robot damage alert, electronic malfunction beep, digital distortion error glitch', 0.6],
  // Dr. Fleisch — verrückter Wissenschaftler
  ['hit_player_dr_fleisch','mad scientist man maniacal short pain exclamation, unhinged hurt laugh, bizarre injury reaction', 0.7],
  // Ingrid — HR-Dame, formell
  ['hit_player_ingrid',   'older professional woman sharp shocked gasp, formal indignant pain reaction, offended hurt sound', 0.6],
  // Kosta — harter Typ, stoisch
  ['hit_player_kosta',    'tough big man very brief stoic deep grunt, barely reacting to pain, macho minimal hurt sound', 0.5],
  // Sabine — Buchhalterin
  ['hit_player_sabine',   'office woman surprised short pain yelp, accountant type, quick high-pitched hurt reaction', 0.5],
  // Carmen — leidenschaftlich, dramatisch
  ['hit_player_carmen',   'passionate dramatic woman pain exclamation "Ay!", Spanish-accented hurt vocalization, emotional pain sound', 0.6],
  // Jurgen — verwirrter Bürokrat
  ['hit_player_jurgen',   'confused middle-aged German man pain grunt, bewildered hurt sound, bureaucrat injury noise', 0.6],
  // Null — mysteriös, Void-Charakter
  ['hit_player_null',     'mysterious ethereal void damage sound, ghostly glitch distortion, otherworldly hurt effect', 0.7],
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
          console.error(`✗  ${name}  HTTP ${res.statusCode}: ${buf.toString().substring(0, 140)}`);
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
  console.log(`Generating ${SOUNDS.length} character hit SFX...\n`);
  for (const [name, prompt, dur] of SOUNDS) {
    await generate(name, prompt, dur);
    await new Promise(r => setTimeout(r, 500));
  }
  console.log('\nDone.');
})();
