// MMC SFX Generator — ElevenLabs Sound Generation API
// Ausführen mit: node generate_sfx.js
// Generiert alle Boss- und Pickup-SFX direkt in assets/sfx/

const https = require('https');
const fs = require('fs');
const path = require('path');

const API_KEY = process.env.ELEVENLABS_API_KEY;
if (!API_KEY) { console.error('ELEVENLABS_API_KEY env var not set. Use: ELEVENLABS_API_KEY=sk_... node generate_sfx.js'); process.exit(1); }
const SFX_DIR = path.join(__dirname, 'assets', 'sfx');

const SOUNDS = [
  // --- Der Server Boss ---
  ['boss_server_salvo',    'sci-fi rapid laser burst, 7 quick electronic data shots fired in rapid succession, digital weapon', 1.5],
  ['boss_server_ring',     'deep omnidirectional electronic energy pulse ring, resonant digital thump radiating outward', 1.2],
  ['boss_server_teleport', 'digital glitch teleport warp, corrupted static crackle followed by sharp whoosh displacement', 1.0],
  ['boss_server_spawn',    'ominous digital hum, corrupted data materializing, eerie electronic summoning drone', 2.0],
  ['boss_server_ueberlast','server overload alarm, buzzing electrical siren, system critical warning buzz', 1.8],
  ['boss_server_phase2',   'ominous system phase transition impact, deep digital warning tone, power surge', 1.2],
  ['boss_server_phase3',   'intense final phase alarm, distorted electronic crescendo, critical system failure', 1.5],

  // --- HR Tribunal Boss ---
  ['boss_tribunal_down',   'heavy courtroom gavel bang, sharp wood impact, tribunal verdict strike', 0.8],
  ['boss_tribunal_revive', 'corporate revival chime, bright upbeat HR notification ding, bureaucratic restore jingle', 1.0],
  ['boss_tribunal_shield', 'compliance shield activation toggle, bureaucratic energy hum, office force field buzz', 0.7],

  // --- Pickups ---
  ['pickup_health',        'warm healing medical chime, gentle restore sound, soft health pickup sparkle', 0.8],
  ['crystal_subtle',       'bright crystal collect sparkle, XP gem tinkle, small magical pickup chime', 0.5],
];

function generate(name, prompt, duration) {
  return new Promise((resolve) => {
    const body = JSON.stringify({ text: prompt, duration_seconds: duration, prompt_influence: 0.4 });
    const options = {
      hostname: 'api.elevenlabs.io',
      path: '/v1/sound-generation',
      method: 'POST',
      headers: {
        'xi-api-key': API_KEY,
        'Content-Type': 'application/json',
        'Content-Length': Buffer.byteLength(body),
      },
    };

    const req = https.request(options, (res) => {
      const chunks = [];
      res.on('data', (d) => chunks.push(d));
      res.on('end', () => {
        const buf = Buffer.concat(chunks);
        if (res.statusCode === 200) {
          const out = path.join(SFX_DIR, name + '.mp3');
          fs.writeFileSync(out, buf);
          console.log(`✓  ${name}  (${(buf.length / 1024).toFixed(1)} KB)`);
        } else {
          console.error(`✗  ${name}  HTTP ${res.statusCode}: ${buf.toString().substring(0, 120)}`);
        }
        resolve();
      });
    });

    req.on('error', (e) => {
      console.error(`✗  ${name}  ${e.message}`);
      resolve();
    });

    req.write(body);
    req.end();
  });
}

(async () => {
  console.log(`Generating ${SOUNDS.length} SFX into ${SFX_DIR}\n`);
  for (const [name, prompt, dur] of SOUNDS) {
    await generate(name, prompt, dur);
    await new Promise(r => setTimeout(r, 400)); // Rate-limit
  }
  console.log('\nDone! Restart Godot to import the new files.');
})();
