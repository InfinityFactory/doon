// What jsnes lacks: tiles in writable memory behind the MMC5. Also used, as it is, by the page.
// Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
export function patch(nes){
 {const t=nes.ppu.palTable;t.curTable[16]=0xbcbcbc;t.makeTables();t.currentEmph=-1;t.setEmphasis(0);nes.ppu.updatePalettes()}
 // the ROM has no tiles of its own: 32K of memory for them, in the 8 banks of 4K that jsnes uses for ROM
 {const r=nes.rom,T=nes.ppu.ptTile[0].constructor;if(!r.vromCount){r.vromCount=8;r.vrom=Array.from({length:8},()=>new Uint8Array(4096));r.vromTile=r.vrom.map(()=>Array.from({length:256},()=>new T))}}
 const st={late:0,exlate:0,on:[]},p=nes.ppu,m=nes.mmap,w=p.vramWrite.bind(p);
 p.vramWrite=v=>{const a=p.vramAddress&16383;if(p.f_bgVisibility||p.f_spVisibility)st.late++;
  if(a<8192){const k=(m.lastChrWrite?m.chrBankB[3]:m.chrBankA[a>>12?7:3])&7,o=a&4095,r=nes.rom.vrom[k],y=o&15;r[o]=v;nes.rom.vromTile[k][o>>4].setScanline(y&7,r[o&~8],r[o|8]);p._incrementVramAddress()}else w(v)};
 const u=p.updateControlReg2.bind(p);p.updateControlReg2=v=>{const a=p.f_bgVisibility;u(v);if(!p.f_bgVisibility&&!p.f_spVisibility)m.inFrame=false;if(v&&!a&&st.on.length<9999)st.on.push([p.scanline-21,p.dot])};
 const c=m.clockIrqCounter.bind(m);m.clockIrqCounter=()=>{if(!m.inFrame){m.inFrame=true;m.irqCounter=0;return}c()};
 const x=m.write.bind(m);m.write=(a,v)=>{if(a>=0x5c00&&a<0x6000&&!m.inFrame)st.exlate++;x(a,v)};
 // the cartridge's banks are read where they are: jsnes copied up to 32K at every change of bank, more than half of its time
 const c8=nes.cpu,R=nes.rom.rom,A=[],O=[],map=()=>{for(let i=0;i<5;i++){const b=m.prgBankReg[i];if(!i||i<4&&!(b&128)){A[3+i]=m.prgRam;O[3+i]=8192*(b&7)}else{A[3+i]=R[((b&127)>>1)%nes.rom.romCount];O[3+i]=8192*(b&1)}}};
 m._syncPrg=map;const x2=m.write;m.write=(a,v)=>{x2(a,v);if(a==0x5113)map()};map();
 c8.read=t=>{const e=c8.cycles+1;if(e<c8.nextEvent){if(t<8192){c8.cycles=e;return c8.dataBus=c8.mem[t&2047]}if(t>=24576){c8.cycles=e;const k=t>>13;return c8.dataBus=A[k][O[k]+(t&8191)]}}return c8._readSlow(t)};
 return st}
// A console with a processor n times faster, for the program only: every 200 cycles screen and sound stand still while it runs on.
// slow: addresses that keep their time, the ones that work with the screen
// more: [start, end, address]: code that sends more pages to the screen while it stands still, and where to say how many (from 4 times on)
export function turbo(nes,slow,more){
 const c=nes.cpu,p=nes.ppu,u=nes.papu,f=c._fetch.bind(c),none=()=>{};let n=1,held=false,on=false,end=0,next=0,a,b,d;
 const all=[[p,'catchUp'],[p,'runCycleExact'],[u,'catchUp'],[c,'_endCycle'],[c,'_updateNextEvent']].map(([o,k])=>[o,k,o[k].bind(o)]);
 const t={get n(){return n},set n(v){n=v;if(more)c.mem[more[2]]=v<4?0:v<8?3:v<16?6:24}};
 const stop=()=>{on=true;a=c.cycles;b=c.ppuCycles;d=p.dotTarget;for(const[o,k]of all)o[k]=none;c.nextEvent=1/0};
 c._fetch=()=>{
  if(more){const pc=c.REG_PC;if(held){if(pc==more[1]){held=false;end=0}}else if(!on&&pc==more[0]){stop();held=true;end=1/0}}
  if(on){if(c.cycles>=end){on=false;for(const[o,k,g]of all)o[k]=g;c.cycles=a;c.ppuCycles=b;p.dotTarget=d;c.nextEvent=0;next=a+200}}
  else if(n>1&&c.cycles>=next&&!c.F_INTERRUPT&&!c.irqFlags&&!c.runIrq&&!c.prevRunIrq){const pc=c.REG_PC+1&65535;
   if(!slow.some(([x,y])=>pc>=x&&pc<y)){stop();end=a+200*(n-1)}}
  return f()};
 return t}
