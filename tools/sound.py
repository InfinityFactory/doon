# Music and sound effects, from the player's own WAD. usage: python3 tools/sound.py <out folder>   (needs numpy)
# Writes sound.inc, read by engine/sound.s. No data of the game is in this file.
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys,struct,os
from collections import defaultdict
import numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from wad import Wad,mine
CPU=1789773;FPS=60.0988;ROWS=32
# ---- music: the notes of a MUS lump -> channel: [(start, pitch, loudness, end)], in ticks of 1/140 s
def mus(m):
  p=struct.unpack_from('<H',m,6)[0];t=0;vol={};on={};N=defaultdict(list)
  while 1:
    b=m[p];p+=1;c=b&15;k=b>>4&7
    if k==0:
      q=m[p]&127;p+=1
      if(c,q)in on: N[c].append(on.pop((c,q))+(t,))
    elif k==1:
      q=m[p];p+=1
      if q&128: vol[c]=m[p];p+=1
      q&=127
      if(c,q)in on: N[c].append(on.pop((c,q))+(t,))
      on[c,q]=(t,q,vol.get(c,100))
    elif k in(2,3): p+=1
    elif k==4: p+=2
    elif k==6: break
    if b&128:
      x=0
      while 1:
        y=m[p];p+=1;x=x*128+(y&127)
        if y<128: break
      t+=x
  return N,t
def period(f): return max(8,min(2047,round(CPU/16/f-1)))
hz=lambda q:440*2**((q-69)/12)
LOWEST=28                                    # note codes: 0 nothing, 1 stop, 2.. pitches from here up
# drums: noise sound (low half of the byte) and triangle sound (high half)
HAT,RIDE,BELL,SNARE,CRASH,SNCR,KICK,CHOKE=range(1,9)
TOM={36:1,50:2,47:3,45:4,41:5}
def drum(s,loud):
  sn=bool(s&{40,38});cr=bool(s&{49,57})
  n=(CHOKE if loud<40 else SNCR if sn else CRASH) if cr else SNARE if sn else HAT if 46 in s else RIDE if 51 in s else BELL if 53 in s else KICK if s else 0
  t=next((TOM[k] for k in(50,47,45,36,41) if k in s),0)
  return n|t<<4
def song(m,bars):
  N,t=mus(m);R=t/bars/ROWS;out=[]
  for c in(1,0,2):                            # lead, second guitar, bass
    r=[0]*(bars*ROWS)
    for a,q,v,e in N[c]:
      i=round(a/R);j=max(i+1,round(e/R))
      if j<len(r) and r[j]==0: r[j]=1
      r[i]=q-LOWEST+2
    # a stop that falls on a note is not needed: notes were written last only for their own row
    for a,q,v,e in N[c]: r[round(a/R)]=q-LOWEST+2
    out.append(r)
  d=defaultdict(set);l=defaultdict(int)
  for a,q,v,e in N[15]: i=min(round(a/R),bars*ROWS-1);d[i].add(q);l[i]=max(l[i],v)
  out.append([drum(d[i],l[i]) if i in d else 0 for i in range(bars*ROWS)])
  pats={};order=[]
  for r in out: order.append([pats.setdefault(tuple(r[i:i+ROWS]),len(pats)) for i in range(0,len(r),ROWS)])
  return list(pats),order,t/140*FPS/(bars*ROWS)
# ---- effects: every two frames the strongest tone goes to the square wave and the rest to the noise
NP=[4,8,16,32,64,96,128,160,202,254,380,508,762,1016,2034,4068]
def centre(x,r):
  s=np.abs(np.fft.rfft(x*np.hanning(len(x)),4096))**2;f=np.fft.rfftfreq(4096,1/r);k=(f>60)&(f<5400);return (s*f)[k].sum()/max(s[k].sum(),1e-9)
def noises():
  g=1;b=np.empty(60000)
  for i in range(len(b)): b[i]=1 if g&1 else -1;g=g>>1|((g^g>>1)&1)<<14
  o=[]
  for p in NP:
    n=int(.25*44100);t=np.arange(n*8)/(44100*8);x=b[(t*CPU/p).astype(int)%len(b)].reshape(-1,8).mean(1);o.append(centre(x,44100))
  return o
def effect(b,cen,gain=1,cut=9):
  _,r,n=struct.unpack_from('<HHI',b);x=np.frombuffer(b[8+16:8+n-16],np.uint8).astype(float)-128;h=r*2/FPS;o=[];big=max(np.sqrt((x[int(i*h):int(i*h+h)]**2).mean()) for i in range(int(len(x)/h)))
  for i in range(int(len(x)/h)):
    a=int(i*h);w=x[max(0,a-int(h/2)):a+int(h*1.5)];w=w-w.mean();loud=np.sqrt((x[a:a+int(h)]**2).mean())/big
    s=np.abs(np.fft.rfft(w*np.hanning(len(w)),8192))**2;f=np.fft.rfftfreq(8192,1/r);k=(f>58)&(f<2400);j=np.argmax(np.where(k,s,0));near=np.abs(f-f[j])<r/len(w)*2.2
    # harmonics of the tone count as tone
    har=near.copy()
    for m in(2,3,4,5): har|=np.abs(f-m*f[j])<r/len(w)*1.5
    ton=s[har].sum()/max(s.sum(),1e-9);amp=min(1,loud*gain)
    tv=round(15*amp*min(1,ton*1.15)**.5) if ton>.25 else 0;nv=round(12*amp*(1-ton)**.5)
    c=centre(w,r);ni=min(range(16),key=lambda q:abs(np.log(cen[q]/c)))
    o.append((0xb0|tv,period(f[j]),nv<<4|ni))
  while o and not(o[-1][0]&15 or o[-1][2]>>4): o.pop()
  return o
SFX=[('DOOR','DSDOROPN',1.2),('DOORC','DSDORCLS',1.2),('LIFT','DSPSTART',1.2),('LIFTE','DSPSTOP',1.2),('SWITCH','DSSWTCHN',1.2),('SWEXIT','DSSWTCHX',1.2),('OOF','DSNOWAY',1.2),
 ('PISTOL','DSPISTOL',1.4),('SHOTGUN','DSSHOTGN',1.4),('ITEM','DSITEMUP',1.2),('WEAPON','DSWPNUP',1.2),('PAIN','DSPLPAIN',1.2),
 ('DIE1','DSPODTH2',1.2),('DIE2','DSPODTH3',1.2),('DIEIMP','DSBGDTH1',1.2),('HURT','DSPOPAIN',1.2),('BANG','DSBAREXP',1.4),('SLOP','DSSLOP',1.2),('DEAD','DSPLDETH',1.2),
 ('SIGHT1','DSPOSIT1',1.2),('SIGHT2','DSPOSIT3',1.2),('SIGHTI','DSBGSIT1',1.2),('CLAW','DSCLAW',1.2),('BALL','DSFIRSHT',1.2),('BURN','DSFIRXPL',1.2),
 ('ROCKET','DSRLAUNC',1.3),('PLASMA','DSPLASMA',1.2),('BFG','DSBFG',1.3),('BFGEND','DSRXPLOD',1.4)]
if __name__=='__main__':
  w=Wad(mine());out=sys.argv[1];pats,order,fr=song(w.lump('D_E1M1'),44);cen=noises();L=[]
  by=lambda n,v:L.append(n+': .byte '+','.join(map(str,v)))
  hi=max(max(p) for p in pats if p) ;top=max(max(pats[i]) for o in order[:3] for i in o)
  pr=[0,0]+[period(hz(q+LOWEST)) for q in range(top-1)]
  L.append('TEMPO=%d\nTEMPOF=%d\nBARS=%d'%(int(fr),round(fr%1*256),len(order[0])))
  by('perl',[p&255 for p in pr]);by('perh',[p>>8 for p in pr])
  tr=[max(2,round(CPU/32/hz(q+LOWEST)-1)) for q in range(30)];by('tril',[0,0]+[p&255 for p in tr]);by('trih',[0,0]+[p>>8 for p in tr])
  for i,o in enumerate(order): by('ord%d'%i,o)
  L.append('patl: .lobytes '+','.join('pt+%d'%(i*ROWS) for i in range(len(pats))));L.append('path: .hibytes '+','.join('pt+%d'%(i*ROWS) for i in range(len(pats))))
  L.append('pt:');[L.append(' .byte '+','.join(map(str,p))) for p in pats]
  size=0;F=[]
  for i,(n,l,g) in enumerate(SFX):
    e=effect(w.lump(l if w.has(l) else 'DSFIRSHT'),cen,g)[:46];L.append('SFX_%s=%d'%(n,i+1));F.append('fx%d: .byte '%(i+1)+','.join('%d,%d,%d,%d'%(a,p&255,p>>8,z) for a,p,z in e)+',0');size+=len(e)*4+1
  L.append('fxl: .lobytes 0,'+','.join('fx%d'%(i+1) for i in range(len(SFX))));L.append('fxh: .hibytes 0,'+','.join('fx%d'%(i+1) for i in range(len(SFX))))
  open(out+'/sound.inc','w').write('; made by tools/sound.py\n'+'\n'.join(L)+'\n')
  open(out+'/fx.inc','w').write('; made by tools/sound.py: the steps of the effects, in the bank of the weapon\n'+'\n'.join(F)+'\n')
  print('patterns',len(pats),'=',len(pats)*ROWS,'bytes; frames a row %.4f'%fr,'; effects',size,'bytes')
