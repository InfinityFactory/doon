// Plays the ROM in the emulator and takes pictures. usage: node run.mjs <rom> <out folder> <steps...>
// step: buttons:frames (u d l r a b, s START, t SELECT, - none), @x,y,angle places the player, =name takes a picture
// Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import fs from 'fs';import {createRequire} from 'module';
const {NES}=createRequire(import.meta.url)('../web/vendor/jsnes.min.js');
import {patch} from '../engine/emulator.mjs';
const [rom,out,...steps]=process.argv.slice(2);let fb;const nes=new NES({onFrame:b=>fb=b,emulateSound:false});nes.loadROM(fs.readFileSync(rom).toString('latin1'));const st=patch(nes);
const sym=Object.fromEntries(fs.readFileSync(rom.replace('.nes','.lbl'),'utf8').trim().split('\n').map(l=>{const a=l.split(' ');return[a[2].slice(1),parseInt(a[1],16)]}));
const M=nes.cpu.mem,w=(a,v)=>{M[a]=v&255},K={u:4,d:5,l:6,r:7,a:0,b:1,t:2,s:3};
const T=[];let d=0;const run=n=>{for(let i=0;i<n;i++){nes.frame();if(M[sym.done]!=d){d=M[sym.done];T.push(M[sym.took])}}};
const fresh=n=>{for(let k=0;k<n;k++){const e=d;for(let i=0;i<400&&d==e;i++)run(1)}run(12)};
const s16=(a,b)=>((M[b]<<8|M[a])<<16>>16);
fresh(4);
for(const s of steps){
  if(s[0]=='@'){const[x,y,a]=s.slice(1).split(',').map(Number),q=a*1024/360&1023;
    // the place counts from the next image on
    w(sym.pxl,x);w(sym.pxh,x>>8);w(sym.pyl,y);w(sym.pyh,y>>8);w(sym.angl,q);w(sym.angh,q>>8);w(sym.floorz,s.split(',')[3]||0);w(sym.floorz+1,(s.split(',')[3]||0)>>8);fresh(4)}
  else if(s[0]=='='){const b=Buffer.alloc(184320);for(let i=0;i<61440;i++){b[i*3]=fb[i]&255;b[i*3+1]=fb[i]>>8&255;b[i*3+2]=fb[i]>>16&255}fs.writeFileSync(out+'/'+s.slice(1)+'.ppm',Buffer.concat([Buffer.from('P6 256 240 255\n'),b]));
    console.log(s.slice(1),'at',s16(sym.pxl,sym.pxh),s16(sym.pyl,sym.pyh),'angle',s16(sym.angl,sym.angh),'zone',M[sym.sub],'floor',s16(sym.floorz,sym.floorz+1),'frames',M[sym.took],'lost',M[sym.lost])}
  else{const[b,n]=s.split(':');for(const c of b)if(c!='-')nes.buttonDown(1,K[c]);run(+n);for(const c of b)if(c!='-')nes.buttonUp(1,K[c]);fresh(3)}
}
console.log('images',d,'frames each: mean',(T.slice(1).reduce((a,b)=>a+b,0)/(T.length-1)).toFixed(0),'most',Math.max(...T.slice(1)),'| late writes',st.late,'colours too late',st.exlate,'screen on at lines',[...new Set(st.on.slice(5).map(o=>o[0]))].join());
