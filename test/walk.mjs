// Walks a stretch of the route with the buttons only; health stays at 100, or the monsters would stop it. usage: node walk.mjs <rom> <route.json> <first leg> <last leg> <out folder>
// Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import fs from 'fs';import {createRequire} from 'module';
const {NES}=createRequire(import.meta.url)('../web/vendor/jsnes.min.js');
import {patch} from '../engine/emulator.mjs';
const [rom,route,a0,b0,out]=process.argv.slice(2),W=JSON.parse(fs.readFileSync(route)),A=+a0,B=Math.min(+b0,W.length-1);
let fb;const nes=new NES({onFrame:b=>fb=b,emulateSound:false});nes.loadROM(fs.readFileSync(rom).toString('latin1'));const st=patch(nes);
const sym=Object.fromEntries(fs.readFileSync(rom.replace('.nes','.lbl'),'utf8').trim().split('\n').map(l=>{const a=l.split(' ');return[a[2].slice(1),parseInt(a[1],16)]})),M=nes.cpu.mem;
const s16=n=>((M[sym[n]+1]<<8|M[sym[n]])<<16>>16),P=()=>[((M[sym.pxh]<<8|M[sym.pxl])<<16>>16),((M[sym.pyh]<<8|M[sym.pyl])<<16>>16)],ang=()=>M[sym.angh]<<8|M[sym.angl];
let fr=0,most=0,lost=0;const image=()=>{const d=M[sym.done];M[sym.health]=100;for(let i=0;i<400&&M[sym.done]==d;i++){nes.frame();fr++}most=Math.max(most,M[sym.took]);lost=Math.max(lost,M[sym.lost])};
const w16=(l,h,v)=>{M[sym[l]]=v&255;M[sym[h]]=v>>8&255};for(let i=0;i<4;i++)image();
if(A){const[x,y,f]=W[A];w16('pxl','pxh',x);w16('pyl','pyh',y);M[sym.floorz]=f&255;M[sym.floorz+1]=f>>8&255;image()}
// holds buttons for n frames right after an image starts: the next image will use them
const press=(k,n)=>{for(const b of k)nes.buttonDown(1,b);for(let i=0;i<n;i++){nes.frame();fr++}for(const b of k)nes.buttonUp(1,b);image();image()};
let bad=0,shots=0;
for(let i=A+1;i<=B;i++){const[x,y]=W[i];let tries=0,near=99;
  for(;tries<26;tries++){const[px,py]=P();const d=Math.hypot(x-px,y-py);if(d<14)break;
    let t=Math.round(Math.atan2(y-py,x-px)*512/Math.PI)-ang();t=((t+512)&1023)-512;
    if(Math.abs(t)>8){press([t>0?6:7],Math.min(40,Math.max(1,Math.round(Math.abs(t)/5))));continue}
    press([4],Math.min(40,Math.max(1,Math.round(d/3))));const[qx,qy]=P();
    if(Math.hypot(qx-px,qy-py)<Math.min(d,6)*.5){nes.buttonDown(1,0);for(let k=0;k<4;k++){nes.frame();fr++}nes.buttonUp(1,0);image();image();image();image()}}
  if(tries==26){bad++;console.log('STUCK leg',i,'to',x,y,'at',P().join(),'angle',ang(),'floor',s16('floorz'));break}}
console.log('legs',A,'-',B,bad?'NO':'ok','at',P().join(),'floor',s16('floorz'),'frames',fr,'slowest image',most,'strips lost',lost,'late',st.late,st.exlate);
const b=Buffer.alloc(184320);for(let i=0;i<61440;i++){b[i*3]=fb[i]&255;b[i*3+1]=fb[i]>>8&255;b[i*3+2]=fb[i]>>16&255}fs.writeFileSync(out+'/r'+A+'.ppm',Buffer.concat([Buffer.from('P6 256 240 255\n'),b]));
if(bad||lost||st.late||st.exlate)process.exit(1);
