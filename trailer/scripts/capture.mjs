import {spawnSync} from 'node:child_process';
import {mkdirSync, readFileSync, writeFileSync, copyFileSync, cpSync, readdirSync, mkdtempSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {homedir} from 'node:os';
import {resolve, dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import ffmpeg from '@ffmpeg-installer/ffmpeg';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const repo = resolve(here, '..');
const raw = resolve(repo, 'dist/trailer/raw');
const media = resolve(here, 'public');
mkdirSync(raw, {recursive: true});
mkdirSync(media, {recursive: true});
mkdirSync(resolve(here,'.cache'), {recursive: true});
// A frozen scratch project lets MovieWriter read the output size before window creation.
// It also prevents concurrent art edits from changing a half-recorded take.
const captureProject = mkdtempSync(resolve(here,'.cache/game-'));
cpSync(resolve(repo,'game'),captureProject,{recursive:true,filter:src=>!src.split('/').some(p=>['.godot','build','native'].includes(p))});
const settings = readFileSync(resolve(captureProject,'project.godot'),'utf8')
  .replace('viewport_width=1440','viewport_width=1920').replace('viewport_height=900','viewport_height=1080')
  .replace('window_width_override=2080','window_width_override=1920').replace('window_height_override=1300','window_height_override=1080')
  .replace('config/custom_user_dir_name="TypingFarmerValley"','config/custom_user_dir_name="TypingFarmerTrailerCapture"');
writeFileSync(resolve(captureProject,'project.godot'),settings);
const saveDir = resolve(homedir(), 'Library/Application Support/TypingFarmerValley');
function saveHashes() {
  let names = [];
  try { names = readdirSync(saveDir).filter(n => n.startsWith('valley-v6.json')).sort(); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  return Object.fromEntries(names.map(n => [n, createHash('sha256').update(readFileSync(resolve(saveDir,n))).digest('hex')]));
}
function run(command, args) {
  const result = spawnSync(command, args, {cwd: repo, encoding: 'utf8', maxBuffer: 16 * 1024 * 1024});
  const output = (result.stdout ?? '') + (result.stderr ?? '');
  process.stdout.write(output);
  if (result.error || result.status !== 0 || /SCRIPT ERROR:|^ERROR:/m.test(output)) {
    throw new Error(`Capture command failed: ${command}: ${result.error ?? result.status}`);
  }
}
const before = saveHashes();
try {
  const godot = process.env.GODOT_BIN ?? resolve(repo, '.tools/godot/Godot.app/Contents/MacOS/Godot');
  run(godot,['--headless','--path',captureProject,'--import']);
  run(godot, [
    '--path', captureProject, '--script', resolve(here,'capture.gd'),
    '--resolution', '1920x1080', '--fixed-fps', '60', '--disable-vsync',
    '--write-movie', resolve(raw,'farm.avi'),
    '--', '--demo', '--showcase', `--capture-dir=${raw}`,
  ]);
} finally {
  const after = saveHashes();
  const unchanged = JSON.stringify(before) === JSON.stringify(after);
  writeFileSync(resolve(raw,'save-verification.json'), JSON.stringify({unchanged,before,after},null,2));
  if (!unchanged) throw new Error('Player save hashes changed during capture.');
}
const events = JSON.parse(readFileSync(resolve(raw,'events.json'),'utf8'));
if (events.harvests !== 4 || events.events.some(e => e.kind === 'harvest' && !e.ok)) throw new Error('Harvest scene failed');
// Drop the initialization frame; encode a browser-readable intermediate once.
run(ffmpeg.path, ['-y','-i',resolve(raw,'farm.avi'),'-vf','trim=start_frame=1,setpts=PTS-STARTPTS',
  '-af','atrim=start=0.016666667,asetpts=PTS-STARTPTS','-t','10',
  '-c:v','libx264','-preset','fast','-crf','16','-pix_fmt','yuv420p',
  '-c:a','aac','-b:a','192k','-movflags','+faststart',resolve(media,'farm.mp4')]);
copyFileSync(resolve(repo,'game/assets/audio/music/day.mp3'),resolve(media,'day.mp3'));
copyFileSync(resolve(repo,'game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf'),resolve(media,'pixel.ttf'));
writeFileSync(resolve(here,'src/events.json'),JSON.stringify(events,null,2)+'\n');

// Original procedural mechanical-key foley: short damped noise plus a wooden body resonance.
const rate = 48000, samples = new Float32Array(rate * 10);
let random = 260906;
for (const event of events.events.filter(e => e.kind === 'key')) {
  const start = Math.round(event.frame / 60 * rate);
  for (let n = 0; n < 3600; n++) {
    random = (1664525 * random + 1013904223) >>> 0;
    const t = n / rate;
    const noise = random / 4294967296 * 2 - 1;
    const hit = noise * Math.exp(-t * 260) * 0.33 + Math.sin(2*Math.PI*(170+event.index*24)*t)*Math.exp(-t*90)*0.25;
    if (start+n < samples.length) samples[start+n] += hit;
  }
}
const wav = Buffer.alloc(44 + samples.length*2);
wav.write('RIFF',0); wav.writeUInt32LE(wav.length-8,4); wav.write('WAVEfmt ',8);
wav.writeUInt32LE(16,16); wav.writeUInt16LE(1,20); wav.writeUInt16LE(1,22);
wav.writeUInt32LE(rate,24); wav.writeUInt32LE(rate*2,28); wav.writeUInt16LE(2,32); wav.writeUInt16LE(16,34);
wav.write('data',36); wav.writeUInt32LE(samples.length*2,40);
samples.forEach((s,i) => wav.writeInt16LE(Math.round(Math.max(-1,Math.min(1,s))*32767),44+i*2));
writeFileSync(resolve(media,'keys.wav'),wav);
console.log('Ready: real scene footage, four verified harvests, original key foley, player saves unchanged.');
