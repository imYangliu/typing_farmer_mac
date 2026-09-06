import {spawnSync} from 'node:child_process';
import {readFileSync, writeFileSync} from 'node:fs';
import {resolve, dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import ffmpeg from '@ffmpeg-installer/ffmpeg';
import ffprobe from '@ffprobe-installer/ffprobe';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const output = resolve(here,'../dist/trailer');
const cinematic=process.argv[2]==='cinematic';
const seconds=cinematic?18:10;
const prefix=cinematic?'cinematic-':'';
const film = resolve(output,cinematic?'valley-cinematic-18s-v2.mp4':'valley-teaser-10s.mp4');
function command(executable,args) {
  const r=spawnSync(executable,args,{encoding:'utf8',maxBuffer:8*1024*1024});
  if (r.status !== 0 || r.error) throw new Error(r.stderr || String(r.error));
  return r;
}
const info=JSON.parse(command(ffprobe.path,['-v','error','-count_frames','-show_streams','-show_format','-of','json',film]).stdout);
const video=info.streams.find(s=>s.codec_type==='video');
const audio=info.streams.find(s=>s.codec_type==='audio');
if (video?.codec_name!=='h264'||video.width!==1920||video.height!==1080||video.r_frame_rate!=='60/1'||Number(video.nb_read_frames)!==seconds*60||audio?.codec_name!=='aac'||Math.abs(Number(info.format.duration)-seconds)>.05) throw new Error('Unexpected video format/duration');
const levels=command(ffmpeg.path,['-i',film,'-vn','-af','volumedetect','-f','null','-']).stderr;
const max=Number(levels.match(/max_volume: ([\d.-]+) dB/)?.[1]);
if (!Number.isFinite(max)||max>=0||max < -40) throw new Error(`Audio silent or clipping: ${max}`);
const saves=JSON.parse(readFileSync(resolve(output,'raw/save-verification.json'),'utf8'));
if (!saves.unchanged) throw new Error('Save verification failed');
for(const frame of cinematic?[140,260,470,650,960]:[30,240,330,525]) {
  command(ffmpeg.path,['-y','-i',film,'-vf',`select=eq(n\\,${frame})`,'-frames:v','1',resolve(output,`${prefix}review-${frame}.png`)]);
}
const report={width:video.width,height:video.height,fps:60,frames:Number(video.nb_read_frames),duration:Number(info.format.duration),video:video.codec_name,audio:audio.codec_name,peakDb:max,playerSavesUnchanged:true};
writeFileSync(resolve(output,`${prefix}verification.json`),JSON.stringify(report,null,2)+'\n');
console.log(report);
