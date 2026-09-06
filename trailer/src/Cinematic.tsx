import React, {useEffect, useState} from 'react';
import {AbsoluteFill, Img, Sequence, cancelRender, continueRender, delayRender, interpolate, staticFile, useCurrentFrame} from 'remotion';
import {Audio, Video} from '@remotion/media';

const clamp = {extrapolateLeft:'clamp',extrapolateRight:'clamp'} as const;
const ease = (frame:number,start:number,end:number) => {
  const t = interpolate(frame,[start,end],[0,1],clamp);
  return t*t*(3-2*t);
};
const fade = (f:number,a:number,b:number) => interpolate(f,[a,a+18,b-18,b],[0,1,1,0],clamp);
const cream='#fff0ce';

// Frame-driven camera motion stays reproducible when Remotion renders frames out of order.
const Artwork:React.FC<{file:string;progress:number;dark?:boolean}>=({file,progress,dark})=><AbsoluteFill style={{overflow:'hidden'}}>
  <Img src={staticFile(file)} style={{width:'100%',height:'100%',objectFit:'cover',transform:`scale(${1.025+progress*0.065}) translateX(${-progress*10}px)`}}/>
  <AbsoluteFill style={{background:dark?'linear-gradient(90deg,#14281ee8 0%,#152c20b3 32%,#14281e22 65%,transparent 100%)':'linear-gradient(90deg,#17261ed9 0%,#18291e88 34%,transparent 65%)'}}/>
</AbsoluteFill>;

const Dust:React.FC<{f:number}>=({f})=><AbsoluteFill style={{pointerEvents:'none'}}>
  {Array.from({length:24},(_,i)=>{
    const x=800+(i*97)%1100;
    const y=((i*131-f*(0.17+(i%3)*0.04))%1080+1080)%1080;
    return <div key={i} style={{position:'absolute',left:x+Math.sin(f/100+i)*22,top:y,width:i%4===0?5:3,height:i%4===0?5:3,borderRadius:'50%',background:'#ffe2a2',opacity:.12+Math.sin(i+f/42)*.09}}/>;
  })}
</AbsoluteFill>;

const Credit:React.FC<{children:React.ReactNode}>=({children})=><div style={{position:'absolute',top:34,right:44,fontSize:18,letterSpacing:2,color:'#f2e4c5',opacity:.75,textShadow:'0 2px 5px #17271e'}}>{children}</div>;

const KeyStrip:React.FC<{sourceFrame:number}>=({sourceFrame})=>{
  const active=sourceFrame>=42&&sourceFrame<=305?Math.min(28,Math.floor((sourceFrame-42)/9))%4:-1;
  return <div style={{display:'flex',gap:12,alignItems:'center'}}>
    {['Q','W','E','R'].map((key,i)=><div key={key} style={{width:52,height:52,display:'grid',placeItems:'center',fontSize:28,borderRadius:6,border:'1px solid #f1dca96b',background:active===i?'#f2d488':'#1b302ada',color:active===i?'#263d2c':cream,transform:`translateY(${active===i?3:0}px)`,boxShadow:active===i?'0 0 22px #ffdb8166':'0 4px 0 #10281faa',textShadow:'none'}}>{key}</div>)}
  </div>;
};

const Gameplay:React.FC=()=>{
  const f=useCurrentFrame();
  return <AbsoluteFill>
    <Video src={staticFile('farm.mp4')} style={{width:'100%',height:'100%'}} volume={.9}/>
    <AbsoluteFill style={{background:'linear-gradient(0deg,#14291ef2 0%,#14291e88 11%,transparent 29%,transparent 88%,#14291e88 100%)'}}/>
    <div style={{position:'absolute',top:32,left:48,fontSize:22,letterSpacing:4}}>溪谷农场</div>
    <Credit>游戏画面 · 演示进度 · 生长加速展示</Credit>
    <div style={{position:'absolute',bottom:66,left:72,opacity:fade(f,12,310)}}>
      <div style={{fontSize:42,marginBottom:22}}>敲下按键，田地回应。</div>
      <KeyStrip sourceFrame={f}/>
    </div>
    <div style={{position:'absolute',bottom:75,left:72,fontSize:48,opacity:fade(f,310,443)}}>收获一点，小小的满足。</div>
    <div style={{position:'absolute',bottom:75,left:72,fontSize:44,opacity:interpolate(f,[440,464],[0,1],clamp)}}>一片农场，陪你把日子慢慢过。</div>
  </AbsoluteFill>;
};

export const Cinematic:React.FC=()=>{
  const f=useCurrentFrame();
  const [fontReady]=useState(()=>delayRender('Load cinematic Chinese font'));
  useEffect(()=>{
    const font=new FontFace('ValleyPixel',`url(${staticFile('pixel.ttf')})`);
    font.load().then(loaded=>{document.fonts.add(loaded);continueRender(fontReady);}).catch(cancelRender);
  },[fontReady]);
  const introOpacity=1-ease(f,155,174);
  const macroReveal=ease(f,162,203);
  const gameReveal=ease(f,310,348);
  const endReveal=ease(f,828,873);
  const endTitle=ease(f,875,916);
  const typedA='今天，'.slice(0,Math.max(0,Math.floor((f-18)/9)+1));
  const typedB='也敲了很多字。'.slice(0,Math.max(0,Math.floor((f-63)/9)+1));
  return <AbsoluteFill style={{background:'#172a20',fontFamily:'ValleyPixel',color:cream,textShadow:'0 3px 0 #13271e66',overflow:'hidden'}}>
    {f<348&&<AbsoluteFill>
      <Artwork file="desk-v2.png" progress={ease(f,0,200)}/>
      <Dust f={f}/>
      <div style={{position:'absolute',top:66,left:82,fontSize:24,letterSpacing:5,opacity:introOpacity}}>溪谷农场</div>
      <div style={{position:'absolute',left:80,top:340,fontSize:78,lineHeight:1.45,letterSpacing:1,opacity:introOpacity}}>
        <div style={{height:114}}>{typedA}</div>
        <div>{typedB}<span style={{display:'inline-block',height:65,width:4,marginLeft:12,background:cream,verticalAlign:'middle',opacity:f<147&&(Math.floor(f/16)%2===0)?1:0}}/></div>
      </div>
      <div style={{position:'absolute',bottom:116,left:85,fontSize:25,letterSpacing:5,opacity:interpolate(f,[114,139,156,174],[0,.8,.8,0],clamp)}}>写代码 · 记笔记 · 写故事</div>
      <Credit>宣传概念画面</Credit>
    </AbsoluteFill>}
    {f>=162&&f<348&&<AbsoluteFill style={{clipPath:`circle(${macroReveal*145}% at 72% 59%)`}}>
      <Artwork file="sprout-v2.png" progress={ease(f,180,345)}/>
      <Dust f={f+300}/>
      <div style={{position:'absolute',left:80,top:330,opacity:fade(f,204,344),transform:`translateY(${(1-ease(f,204,230))*12}px)`}}>
        <div style={{fontSize:72,lineHeight:1.4}}>让它们，</div>
        <div style={{fontSize:72,lineHeight:1.4,color:'#f7d68f'}}>长出一点收获。</div>
      </div>
      <Credit>宣传概念画面</Credit>
    </AbsoluteFill>}
    <Sequence from={310} durationInFrames={564} name="真实游戏 · 按键生长与收获" premountFor={30}>
      <AbsoluteFill style={{clipPath:`circle(${gameReveal*145}% at 52% 53%)`}}><Gameplay/></AbsoluteFill>
    </Sequence>
    {f>=828&&<AbsoluteFill style={{clipPath:`circle(${endReveal*145}% at 73% 55%)`}}>
      <Artwork file="sprout-v2.png" progress={ease(f,828,1080)*.55} dark/>
      <Dust f={f+400}/>
      <div style={{position:'absolute',left:90,top:280,opacity:endTitle,transform:`translateY(${(1-endTitle)*22}px)`}}>
        <div style={{fontSize:23,letterSpacing:7,marginBottom:30,color:'#dacb9d'}}>把敲击，种进生活</div>
        <div style={{fontSize:118,letterSpacing:8,lineHeight:1.2}}>溪谷农场</div>
        <div style={{height:3,width:interpolate(f,[905,972],[0,148],clamp),background:'#dfbc73',margin:'36px 0 30px'}}/>
        <div style={{fontSize:36,letterSpacing:2}}>让日常，长出一点收获。</div>
        <div style={{fontSize:24,letterSpacing:4,marginTop:76,color:'#d7d7b4'}}>macOS · 键盘农场</div>
      </div>
      <Credit>宣传概念画面</Credit>
    </AbsoluteFill>}
    <AbsoluteFill style={{background:'#11251c',opacity:interpolate(f,[0,18,1056,1079],[.65,0,0,1],clamp)}}/>
    <Audio src={staticFile('cinematic-foley.wav')} volume={.75}/>
    <Audio src={staticFile('day.mp3')} trimBefore={720} volume={frame=>interpolate(frame,[0,36,920,1079],[.08,.30,.30,0],clamp)}/>
  </AbsoluteFill>;
};
