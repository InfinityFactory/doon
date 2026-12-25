# The page: emulator and ROM, with what the emulator lacks, the speeds of the processor (Q), and the keys of the weapons: F fires (START), C changes weapon (A and B), K gives them all (SELECT and START), 2 to 7 take one of those the player has. usage: page.py <out.html>
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys,re,subprocess
out=sys.argv[1];subprocess.run([sys.executable,'tools/build_page.py','web/page.json','build/ndoom.nes',out],check=True)
L={l.split()[2][1:]:int(l.split()[1],16) for l in open('build/ndoom.lbl')}
t=open(out,encoding='utf-8').read();e=open('engine/emulator.mjs').read().replace('export ','')
a=t.index('{const t=nes.ppu.palTable');b=t.index('\n',a)
t=t[:a]+e+"patch(nes);const fast=turbo(nes,[[%d,%d],[%d,%d]],[%d,%d,%d]);"%tuple(L[k] for k in('send','fastend','irq','hidx','many','manye','extra'))+'''
const tb=document.createElement('button');b.after(' ',tb);const SP={1:'real NES',2:'overclocked NES x2',8:'x8, emulator only',16:'x16, emulator only',32:'x32, emulator only'};
const tl=()=>tb.textContent='Speed: '+SP[fast.n]+' (Q)';const tg=()=>{const k=Object.keys(SP);fast.n=+k[(k.indexOf(''+fast.n)+1)%k.length];tl();tb.blur()};
tb.onclick=tg;addEventListener('keydown',e=>{if(!e.repeat&&/^[qt]$/i.test(e.key))tg()});tl();
let cw=0;const two=b=>{if(cw)return;cw=1;start();const t0=nf;nes.buttonUp(1,3);
const s=()=>{const d=nf-t0;if(d<3)return setTimeout(s,8);if(cw==1){cw=2;nes.buttonDown(1,b);nes.buttonDown(1,3)}if(d<7)return setTimeout(s,8);nes.buttonUp(1,b);nes.buttonUp(1,3);cw=0};s()};
addEventListener('keydown',e=>{if(e.repeat||e.ctrlKey||e.metaKey||e.altKey)return;const m=nes.cpu.mem;if(/^k$/i.test(e.key))two(2);
else if(/^c$/i.test(e.key)){let n=m[HAND];do n=(n+1)%6;while(n&&!(m[OWNED]>>n-1&1));if(m[HEALTH]&&m[HAND]!=n)m[WANT]=n+1}
else if(/^[2-7]$/.test(e.key)){const n=e.key-2;if(m[HEALTH]&&m[HAND]!=n&&(!n||m[OWNED]>>n-1&1))m[WANT]=n+1}});'''+t[b:]
for k in('HEALTH','HAND','OWNED','WANT'): t=t.replace('m[%s]'%k,'m[%d]'%L[k.lower()])
assert t.count('Enter:3,')==1;t=t.replace('Enter:3,','Enter:3,f:3,F:3,')
open(out,'w',encoding='utf-8').write(t)
