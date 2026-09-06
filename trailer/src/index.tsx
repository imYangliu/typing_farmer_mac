import React, {useEffect, useState} from 'react';
import {AbsoluteFill, Composition, cancelRender, continueRender, delayRender, interpolate, registerRoot, staticFile, useCurrentFrame} from 'remotion';
import {Audio, Video} from '@remotion/media';
import {Cinematic} from './Cinematic';

const clamp = {extrapolateLeft: 'clamp', extrapolateRight: 'clamp'} as const;
const fade = (f: number, start: number, end: number) => interpolate(f,[start,start+18,end-18,end],[0,1,1,0],clamp);

const Teaser: React.FC = () => {
  const f = useCurrentFrame();
  const [fontReady] = useState(() => delayRender('Load Chinese pixel font'));
  useEffect(() => {
    const font = new FontFace('ValleyPixel', `url(${staticFile('pixel.ttf')})`);
    font.load().then(loaded => {document.fonts.add(loaded); continueRender(fontReady);}).catch(cancelRender);
  }, [fontReady]);
  const keyIndex = f >= 42 && f <= 305 ? Math.min(28,Math.floor((f-42)/9))%4 : -1;
  const title = interpolate(f,[457,490],[0,1],clamp);
  const labelStyle: React.CSSProperties = {fontFamily:'ValleyPixel',color:'#fff1d0',textShadow:'0 3px 0 #283626, 0 5px 18px #162619aa'};
  return <AbsoluteFill style={{backgroundColor:'#203324',...labelStyle}}>
    <Video src={staticFile('farm.mp4')} style={{width:'100%',height:'100%'}} volume={0.85}/>
    <AbsoluteFill style={{background:'linear-gradient(180deg,rgba(10,27,20,.67) 0%,rgba(10,27,20,.15) 24%,transparent 40%,transparent 76%,rgba(10,27,20,.66) 100%)'}}/>
    <div style={{position:'absolute',top:58,left:76,fontSize:20,letterSpacing:5,opacity:interpolate(f,[430,465],[0.85,0],clamp)}}>溪谷农场 / 游戏画面</div>
    <div style={{position:'absolute',top:108,left:72,fontSize:64,lineHeight:1.2,opacity:fade(f,0,174),transform:`translateY(${interpolate(f,[0,25],[12,0],clamp)}px)`}}>每一次敲击，</div>
    <div style={{position:'absolute',top:108,left:72,fontSize:64,lineHeight:1.2,opacity:fade(f,180,379)}}>都在悄悄生长。</div>
    <div style={{position:'absolute',bottom:64,left:76,display:'flex',alignItems:'center',gap:14,opacity:fade(f,24,323)}}>
      {['Q','W','E','R'].map((k,i)=><div key={k} style={{width:58,height:58,display:'flex',alignItems:'center',justifyContent:'center',fontSize:30,border:`2px solid ${keyIndex===i ? '#ffe298' : '#e1d5ac80'}`,borderRadius:7,background:keyIndex===i?'#f3d78e':'#1d342ccc',color:keyIndex===i?'#2d412d':'#ecddb2',boxShadow:keyIndex===i?'0 0 22px #e2d59050':'0 5px 0 #14251d90',transform:`translateY(${keyIndex===i?3:0}px)`,textShadow:'none'}}>{k}</div>)}
      <div style={{fontSize:26,marginLeft:10}}>敲下按键，对应田地生长</div>
    </div>
    <div style={{position:'absolute',bottom:76,left:76,fontSize:40,opacity:fade(f,311,451)}}>收获一点小小的满足。</div>
    <div style={{position:'absolute',top:75,left:0,right:0,textAlign:'center',opacity:title,transform:`translateY(${(1-title)*12}px)`}}>
      <div style={{fontSize:84,letterSpacing:12}}>溪谷农场</div>
      <div style={{fontSize:29,marginTop:22,letterSpacing:5}}>让日常，长出一点收获。</div>
    </div>
    <div style={{position:'absolute',bottom:62,left:0,right:0,textAlign:'center',fontSize:23,letterSpacing:4,opacity:title}}>一款陪你打字的 Mac 农场游戏</div>
    <div style={{position:'absolute',bottom:22,right:34,fontSize:18,opacity:0.8}}>演示进度 · 生长与输入加速展示</div>
    <AbsoluteFill style={{background:'#17281e',opacity:interpolate(f,[580,599],[0,0.95],clamp)}}/>
    <Audio src={staticFile('keys.wav')} volume={0.72}/>
    <Audio src={staticFile('day.mp3')} trimBefore={600} volume={frame=>interpolate(frame,[0,55,480,599],[0,0.28,0.28,0],clamp)}/>
  </AbsoluteFill>;
};

registerRoot(() => <>
  <Composition id="ValleyTeaser" component={Teaser} durationInFrames={600} fps={60} width={1920} height={1080}/>
  <Composition id="ValleyCinematic" component={Cinematic} durationInFrames={1080} fps={60} width={1920} height={1080}/>
</>);
