// Build the storybook trailer from one isolated playthrough. Supply an AVI to re-edit a take.
import {execFileSync} from 'node:child_process';
import {mkdirSync, writeFileSync} from 'node:fs';
import {resolve, dirname} from 'node:path';
import {fileURLToPath} from 'node:url';
import ffmpeg from '@ffmpeg-installer/ffmpeg';
import ffprobe from '@ffprobe-installer/ffprobe';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const work = resolve(root, 'dist/trailer/storybook');
const engine = process.env.GODOT_BIN || resolve(root, '.tools/godot/Godot.app/Contents/MacOS/Godot');
const avi = process.argv[2] ? resolve(process.argv[2]) : resolve(work, 'take.avi');
mkdirSync(work, {recursive:true});
const run = (exe, args) => execFileSync(exe, args, {cwd:work, encoding:'utf8', maxBuffer:4*1024*1024});
const ff = (...args) => run(ffmpeg.path, ['-loglevel','error','-y', ...args]);

if (!process.argv[2]) {
  const log = run(engine, [
    '--path', resolve(root, 'game'), '--fixed-fps','60','--disable-vsync','--quit-after','2050',
    '--script', resolve(root,'trailer/storybook.gd'), '--write-movie', avi,
    '--','--demo','--showcase',
  ]);
  console.log(log);
  if (!log.includes('2040 frames, catch=1, letters=6')) throw new Error('Incomplete recording');
}

// 原声中的水花、收获与阿麦保留。另做键帽的按下和回弹声、纸张摩擦及盖章声。
const rate = 48000;
const foley = new Float32Array(rate*30);
let seed = 34441;
const noise = () => ((seed = (Math.imul(1664525,seed)+1013904223)>>>0)/2147483648-1);
const sine = (f,t) => Math.sin(2*Math.PI*f*t);
function layer(start, seconds, sample) {
  const first = Math.round(start*rate);
  for(let i=0;i<rate*seconds;i++) foley[first+i] += sample(i/rate);
}
function tap(start, freq, gain) {
  layer(start,.12,t=>gain*(.34*noise()*Math.exp(-240*t)
    + (.27*sine(freq,t)+.13*sine(freq*2.51,t))*Math.exp(-72*t)));
  layer(start+.075,.04,t=>gain*(.09*noise()+.06*sine(4*freq,t))*Math.exp(-165*t));
}
for(const [i, frame] of [17,45,71,98,125,152,179,234,283,626,798].entries()) {
  tap(frame/60, i<7 ? 218+27*(i%4) : 139, i<7 ? .55 : .69);
}
function paper(start, duration, level) {
  let last = 0;
  layer(start,duration,t=>{
    last = .91*last+.09*noise();
    return level*last*Math.sin(Math.PI*t/duration)**2*(1+.32*sine(18,t));
  });
}
for(const at of [9.43,19.9,26.96]) {
  paper(at-.32,.30,.31);
  tap(at,124,.75);
}
paper(22.06,.42,.48);
paper(26.1,.54,.48);
for(let i=0;i<4;i++) {
  const at = 22.6+.45*i;
  paper(at,.30,.37);
  tap(at+.31,213+28*i,.34);
}
writeFileSync(resolve(work,'foley.f32'),Buffer.from(foley.buffer));

const edit = [
  "[0:v]select='lt(n,2040)*not(between(n,930,1169))',setpts=N/(60*TB)," +
  'crop=iw:iw*9/16:0:(ih-oh)/2,scale=1920:1080:flags=lanczos:in_range=full:out_range=tv:out_color_matrix=bt709,setsar=1[v]',
  '[0:a]asplit=2[a][b]',
  '[a]atrim=end=15.5,asetpts=PTS-STARTPTS[first]',
  '[b]atrim=start=19.5:end=34,asetpts=PTS-STARTPTS[last]',
  '[first][last]concat=n=2:v=0:a=1,volume=14dB[game]',
  '[1:a]atrim=end=30,aresample=48000,afade=t=in:d=0.22,afade=t=out:st=27.7:d=2.3,volume=-2dB[music]',
  '[2:a]pan=stereo|c0=c0|c1=c0[fx]',
  '[music][game][fx]amix=inputs=3:normalize=0:duration=first,alimiter=limit=0.84:attack=4:release=75:level=false[mix]',
].join(';');
const codec = ['-c:v','libx264','-preset','medium','-pix_fmt','yuv420p',
  '-color_primaries','bt709','-color_trc','bt709','-colorspace','bt709',
  '-c:a','aac','-movflags','+faststart','-metadata','title=溪谷农场 · 阿麦把四季寄给你'];
const master = 'valley-storybook-1080p.mp4';
const web = 'valley-storybook.mp4';
ff('-i',avi,'-i',resolve(root,'game/assets/audio/music/bakery.mp3'),
  '-f','f32le','-ar','48000','-ac','1','-i','foley.f32','-filter_complex',edit,
  '-map','[v]','-map','[mix]',...codec,'-crf','17','-b:a','192k','-t','30',master);
ff('-i',master,'-vf','fps=30,scale=1280:720:flags=lanczos',...codec,'-crf','20','-b:a','160k',web);
ff('-ss','28','-i',web,'-frames:v','1','-q:v','2','valley-storybook.jpg');

for(const [video,width,frames] of [[master,1920,1800],[web,1280,900]]) {
  const data = JSON.parse(run(ffprobe.path,['-v','error','-count_frames','-show_streams','-show_format','-of','json',video]));
  const v = data.streams.find(s=>s.codec_type==='video');
  const a = data.streams.find(s=>s.codec_type==='audio');
  if(v?.codec_name!=='h264' || v.width!==width || v.height*16!==width*9 || a?.codec_name!=='aac'
    || +v.nb_read_frames!==frames || Math.abs(+data.format.duration-30)>.05) throw new Error('Bad export '+video);
  console.log(video, v.width, v.height, v.nb_read_frames, a.codec_name, data.format.duration);
}
