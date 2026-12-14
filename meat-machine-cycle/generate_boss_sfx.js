// node generate_boss_sfx.js — CEO Mech + Fleischwolf KI Boss SFX
const https = require('https');
const fs    = require('fs');
const path  = require('path');

const API_KEY = process.env.ELEVENLABS_API_KEY;
if (!API_KEY) { console.error('ELEVENLABS_API_KEY env var not set. Use: ELEVENLABS_API_KEY=sk_... node generate_boss_sfx.js'); process.exit(1); }
const SFX_DIR = path.join(__dirname, 'assets', 'sfx');

const SOUNDS = [
  // --- CEO Mech ---
  ['boss_ceo_spawn',   'evil corporate machine powering up, heavy servo whir, mechanical villain boot sequence, deep industrial hum', 2.0],
  ['boss_ceo_phase2',  'distorted robotic angry voice growling Das eskaliere ich jetzt, corporate robot escalating threat, mechanical rage', 1.8],
  ['boss_ceo_phase3',  'distorted mechanical robot screaming IHR SEID ALLE GEFEUERT, corporate boss rage, evil robot shouting firing everyone', 2.0],
  ['boss_ceo_laser',   'corporate laser cannon charging high pitched whine then energy beam sweep firing, sci-fi laser sweep', 1.5],
  ['boss_ceo_salvo',   'rapid mechanical bullet salvo burst, corporate weapons spread fire, quick robotic volley', 1.0],
  ['boss_ceo_slam',    'massive mechanical robot ground pound, seismic shockwave impact, heavy mech landing slam', 1.2],
  ['boss_ceo_drones',  'swarm of corporate surveillance drones launching, mechanical whir buzz deployment sound', 1.0],

  // --- Fleischwolf KI ---
  ['boss_fleisch_spawn',        'horrifying industrial meat grinder machine starting up, grinding gears horror, wet mechanical abomination awakening', 2.5],
  ['boss_fleisch_phase2',       'meat processing machine accelerating, wet grinding intensifying, organic horror machinery ramping up', 1.5],
  ['boss_fleisch_phase3',       'critical meat grinder overload chaos, grinding screech crescendo, industrial horror system failure', 1.8],
  ['boss_fleisch_ring',         'rapid radial burst of projectiles spinning outward, grinding mechanical ring fire', 0.8],
  ['boss_fleisch_salve',        'targeted mechanical salvo, rapid spread burst of shots, meat machine weapon fire', 0.8],
  ['boss_fleisch_ueberlast',    'machine overload critical screech alarm, flesh grinder overheat, industrial horror siren', 1.5],
  ['boss_fleisch_spawn_enemy',  'wet organic squelch pop, grotesque recycled enemy oozing out, meat machine ejecting creature', 0.7],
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
  console.log(`Generating ${SOUNDS.length} boss SFX into ${SFX_DIR}\n`);
  for (const [name, prompt, dur] of SOUNDS) {
    await generate(name, prompt, dur);
    await new Promise(r => setTimeout(r, 500));
  }
  console.log('\nDone.');
})();
