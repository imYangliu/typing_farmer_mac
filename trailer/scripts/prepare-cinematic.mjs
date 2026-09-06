import {copyFileSync,mkdirSync,writeFileSync} from 'node:fs';
import {resolve,dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
const here=resolve(dirname(fileURLToPath(import.meta.url)),'..');
const media=resolve(here,'public');
mkdirSync(media,{recursive:true});
for(const name of ['desk-v2.png','sprout-v2.png']) copyFileSync(resolve(here,'assets',name),resolve(media,name));
copyFileSync(resolve(here,'../game/assets/audio/music/day.mp3'),resolve(media,'day.mp3'));
copyFileSync(resolve(here,'../game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf'),resolve(media,'pixel.ttf'));

// One deterministic soundtrack aligns introductory typing, game inputs and three soft camera transitions.
const rate=48000,samples=new Float32Array(rate*18);
let random=260906;
const noise=()=>{random=(1664525*random+1013904223)>>>0;return random/4294967296*2-1;};
const keyFrames=[18,27,36,...Array.from({length:8},(_,i)=>63+i*9),...Array.from({length:29},(_,i)=>352+i*9)];
for(const frame of keyFrames){
  const start=Math.round(frame/60*rate);
  for(let n=0;n<3600;n++){
    const t=n/rate;
    samples[start+n]+=noise()*Math.exp(-t*260)*.27+Math.sin(2*Math.PI*190*t)*Math.exp(-t*90)*.20;
  }
}
for(const frame of [162,310,828]){
  const start=Math.round(frame/60*rate),count=Math.round(.58*rate);
  let smooth=0;
  for(let n=0;n<count;n++){
    smooth=.94*smooth+.06*noise();
    samples[start+n]+=smooth*Math.pow(Math.sin(n/count*Math.PI),2)*.24;
  }
}
const wav=Buffer.alloc(44+samples.length*2);
wav.write('RIFF',0);wav.writeUInt32LE(wav.length-8,4);wav.write('WAVEfmt ',8);
wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22);
wav.writeUInt32LE(rate,24);wav.writeUInt32LE(rate*2,28);wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34);
wav.write('data',36);wav.writeUInt32LE(samples.length*2,40);
samples.forEach((s,i)=>wav.writeInt16LE(Math.round(Math.max(-1,Math.min(1,s))*32767),44+i*2));
writeFileSync(resolve(media,'cinematic-foley.wav'),wav);
console.log('Cinematic assets and 18-second synchronized foley ready.');
