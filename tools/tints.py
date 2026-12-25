# From a picture of DOOM to the three tints and the black of a NES palette. What each point is made of (skin, metal, blood, cloth...) is read from its place in
# the palette of DOOM, and each material has its own tints: details stay, and an armour does not turn into skin. A dark line goes around, outside the picture.
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import numpy as np
K,G,A,B=0,1,2,3                                            # black, dark grey, and the two that change with the palette
SK,TN,OL,MT,RD,GR,BL,YE,WH=range(9)                        # skin, tan, olive, metal, red, green, blue, yellow, white
MAT=[0]*256
for a,b,m in((0,12,MT),(13,15,GR),(16,47,RD),(48,79,SK),(80,111,MT),(112,127,GR),(128,151,TN),(152,159,OL),(160,167,YE),(168,168,WH),(169,191,RD),(192,207,BL),(208,231,YE),(232,239,SK),(240,247,BL),(248,249,YE),(250,254,RD),(255,255,SK)):
  for i in range(a,b+1): MAT[i]=m
# material: tints from dark to light, brightness of the first and of the last. None: all the others
_men={SK:([K,A,B],.10,.66),RD:([K,A],-.02,.17),WH:([B],0,1),YE:([A,B],.2,.55)};_blood=([K,A,A,B],-.12,.62)
R={
'POSS':{**_men,TN:([K,G],.16,.52),OL:([K,A],-.02,.42),MT:([K,G],.12,.50),GR:([K,A],.1,.6)},   # tan is the armour: grey, never skin
'SPOS':{**_men,TN:([K,G,B],.1,.8),OL:([K,G],.1,.5),MT:([K,G],.0,.24),GR:([K,G],.1,.6)},
'TROO':{SK:([K,A],.09,.345),TN:([K,A],.09,.37),MT:([K,G,B],.1,.66),WH:([B],0,1),RD:([K,A],.0,.42),YE:([A,B],.2,.7),OL:([K,G],.1,.5),GR:([K,G],.1,.5)},
'burst':{**_men,RD:([K,A,A,B],-.10,.62),SK:([K,A,B],.02,.7),TN:([K,A,B],.02,.7),OL:([K,A],-.1,.3),MT:([K,A,B],.0,.8),GR:([K,A],0,.3)},
'BAR1':{None:([K,G,B],.02,.66),SK:([K,A],.1,.5)},
'BEXP':{RD:([K,A,A,B],-.14,.72),YE:([A,B],.2,.55),WH:([B],0,1),None:([K,G,B],.02,.75)},
'BEXP0':{None:([K,G,B],.10,.80),RD:([K,A],0,.4),YE:([A],0,1),SK:([K,A],.1,.5)},
'MEDI':{RD:([A],0,1),None:([K,G,B],.10,.66)},'STIM':{RD:([A],0,1),None:([K,G,B],.10,.66)},
'CLIP':{YE:([B],0,1),None:([K,G,A],.06,.60)},'SHEL':{RD:([A],0,1),YE:([B],0,1),None:([K,G],0,1)},
'SHOT':{SK:([K,A],.08,.42),None:([K,G,B],.05,.60)},'SBOX':{RD:([A],0,1),SK:([K,A],.1,.5),TN:([K,A],.1,.5),YE:([A,B],.2,.9),None:([K,G,B],.18,.62)},
'BON2':{SK:([K,A],.1,.45),TN:([K,A],.1,.45),None:([K,G,B],.06,.60)},'COLU':{YE:([B],0,1),None:([K,G,A,B],.0,.75)},
'BON1':{BL:([K,A],-.03,.06),None:([K,G],0,.5)},'ARM2':{BL:([K,A],-.01,.062),None:([K,A],0,.3)},'ARM1':{GR:([K,B],.05,.34),None:([K,B],0,.3)},
'AMMO':{GR:([K,B],.02,.17),OL:([K,B],.02,.3),None:([K,G],-.1,.3)},
'PUFF':{None:([K,G,B],.05,.7),YE:([B],0,1)},'BLUD':{RD:([K,A],0,.12),None:([K,A,B],.05,.7)},'BAL1':{RD:([K,A,B],-.05,.60),YE:([B],0,1),WH:([B],0,1),None:([K,A,B],.05,.7)}}
R.update({'MISL':{RD:([K,A,A,B],-.05,.72),YE:([A,B],.2,.55),WH:([B],0,1),None:([K,G,B],.02,.75)},
'PLSS':{BL:([K,K,G,A],-.10,.72),None:([G,A],.0,.8)},'BFS1':{GR:([K,B,B,A],-.05,.62),YE:([A],0,1),WH:([A],0,1),None:([B,A],0,.9)},
'MGUN':{SK:([K,A],.08,.42),None:([K,G,B],.02,.62)},'LAUN':{SK:([K,A],.08,.42),TN:([K,A],.08,.5),None:([K,G,B],.02,.52)},'BROK':{RD:([A],0,1),SK:([K,A,B],.05,.62),TN:([K,A,B],.05,.62),None:([K,G,B],.05,.62)}})
R['PLSE']=R['PLSS'];R['BFE1']=R['BFE2']=R['BFS1']
def burst(n): return n[4]>={'POSS':'N','SPOS':'N','TROO':'O'}.get(n[:4],'~')   # blown to pieces: blood, whoever it was
def rules(n,pal):
  k=n[:4]
  if burst(n): return R['burst']
  if k=='BEXP' and pal==0: return R['BEXP0']
  return {**R[k],RD:_blood} if k in('POSS','SPOS') and n[4]>='I' else R[k]   # the dead: more blood
def around(v,s,r=2):                                       # mean of the picture around each point
  h,w=v.shape;a=np.zeros((h,w));n=np.zeros((h,w));V=np.pad(np.where(s,v,0),r);M=np.pad(s.astype(float),r)
  for i in range(2*r+1):
    for j in range(2*r+1): a+=V[i:i+h,j:j+w];n+=M[i:i+h,j:j+w]
  return a/np.maximum(n,1)
def face(t,o):                                             # of the imp: small red spots are eyes, and shine; a large one is the mouth
  red=(t>=169)&(t<=191);seen=set()
  for p in zip(*np.nonzero(red)):
    if p in seen: continue
    g=[p];seen.add(p)
    for a,b in g:
      for q in((a+i,b+j) for i in(-1,0,1) for j in(-1,0,1)):
        if q not in seen and 0<=q[0]<len(t) and 0<=q[1]<len(t[0]) and red[q]: seen.add(q);g.append(q)
    for q in g: o[q]=B if len(g)<=3 else K
def convert(name,t,ox,oy,pal,P,DOTS):                      # -> 0-3 or -1, origin
  k=name[:4];blood=burst(name);t=np.array([[-1 if v is None else v for v in r] for r in t])
  if not blood: t=np.pad(t,((1,0),(1,1)),constant_values=-1);ox+=1;oy+=1   # room for the line around
  s=t>=0;v=np.where(s,(np.array(P,float)[np.maximum(t,0)]@[.3,.59,.11])/255,0);v=v+(.3 if blood else .6)*(v-around(v,s));tab=rules(name,pal);o=np.full(t.shape,-1)
  for y,x in zip(*np.nonzero(s)):
    c,lo,hi=tab.get(MAT[t[y,x]]) or tab[None];p=(v[y,x]-lo)/(hi-lo)*(len(c)-1)+(DOTS[y&3][x&3]-7.5)/16*.6;o[y,x]=c[int(np.clip(round(p),0,len(c)-1))]
  if k=='TROO' and name[4]<'I': face(t,o)
  if k in('POSS','SPOS'): o[:9][(t[:9]>=168)&(t[:9]<=191)]=K   # their eyes
  if not blood: q=np.pad(s,1);o[~s&(q[:-2,1:-1]|q[2:,1:-1]|q[1:-1,:-2]|q[1:-1,2:])]=K
  return o,ox,oy
