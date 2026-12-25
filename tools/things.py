# Monsters and objects of the level: things.bin (pictures) and thingtab.bin (tables), from the player's own copy of DOOM.
# Also what lives and dies: lifeg.inc, lifec.inc (tables for life.s and events.s) and blast.bin.
# usage: python3 tools/things.py <output folder>
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
# A picture: columns, half of the x of its origin, y of its origin, rows; for each column the offset (16 bits) of its rows from the start of the picture:
# first row, how many rows, a byte each (0 where one sees through). A column is 2 units wide.
# The byte: bits 0-1 colour of the left half, 2-3 of the right half (0-3 of the palette of the picture), 4 and 5 which halves are solid. No picture crosses a bank of 8K.
import sys,os,struct
import numpy as np
sys.path.insert(0,os.path.dirname(__file__))
import pixels as X,tints
W,P=X.W,np.array(X.P,float)
OBJECTS=['BAR1','BEXP','CLIP','SHEL','STIM','MEDI','BON1','BON2','ARM1','ARM2','SHOT','AMMO','SBOX','COLU','PUFF','BLUD','BAL1','MGUN','LAUN','BROK','MISL','PLSS','PLSE','BFS1','BFE1','BFE2']
def lumps(k):
  a,b=[next(i for i,d in enumerate(W.dir) if d[0]==n) for n in('S_START','S_END')]
  return [d[0] for d in W.dir[a+1:b] if d[0][:4]==k]
FORCE={'POSS':3,'SPOS':3,'TROO':0,'MEDI':3,'STIM':3,'BAR1':0,'BEXP':3,'BAL1':3,'BLUD':3,'COLU':1,'CLIP':1,'SHEL':3,'SBOX':0,'SHOT':0,'PUFF':0,'BON2':0,'BON1':2,'ARM1':2,'ARM2':2,'AMMO':2,'MGUN':0,'LAUN':0,'BROK':3,'MISL':3,'PLSS':2,'PLSE':2,'BFS1':2,'BFE1':2,'BFE2':2}
_m={}
def pal_of(n): return 0 if n[:5] in('BEXPA','BEXPB') else 3 if tints.burst(n) else FORCE[n[:4]]
def flatpic(name):                                         # -> 0-3 or -1, origin
  if name not in _m: _m[name]=tints.convert(name,*W.patch(name),pal_of(name),X.P,X.DOTS)
  return _m[name]
def pack(name):
  q,ox,oy=flatpic(name);s=ox&1;h,w=q.shape;q=np.pad(q,((0,0),(s,(w+s)&1)),constant_values=-1);ox+=s;w=q.shape[1]//2
  l,r=q[:,::2],q[:,1::2];b=np.where(l>=0,l|16,0)|np.where(r>=0,r<<2|32,0);d=bytearray([w,ox//2&255,oy&255,h])+bytearray(2*w)
  for x in range(w):
    d[4+2*x]=len(d)&255;d[5+2*x]=len(d)>>8
    n=np.nonzero(b[:,x])[0];y,e=(n[0],n[-1]+1) if len(n) else (0,0);d+=bytes([y,e-y])+bytes(int(v) for v in b[y:e,x])
  return d
def unpack(d):                                             # the other way, to check
  w,ox,oy,h=d[:4];o=np.full((h,2*w),-1)
  for x in range(w):
    p=d[4+2*x]|d[5+2*x]<<8
    for j in range(d[p+1]):
      v=d[p+2+j]
      if v&16: o[d[p]+j,2*x]=v&3
      if v&32: o[d[p]+j,2*x+1]=v>>2&3
  return o
def frames(k):                                             # letter -> eight pictures (index in lumps, mirrored), from the front, counterclockwise
  o={}
  for i,l in enumerate(lumps(k)):
    for c,r,m in((l[4],l[5],0),(l[6:7],l[7:8],1)):
      if c:
        for z in(range(8) if r=='0' else [int(r)-1]): o.setdefault(c,[None]*8)[z]=(i,m)
  return o
TYPES={3004:'POSS',9:'SPOS',3001:'TROO',2035:'BAR1',2012:'MEDI',2011:'STIM',2007:'CLIP',2008:'SHEL',2014:'BON1',2015:'BON2',2028:'COLU',2018:'ARM1',2019:'ARM2',2001:'SHOT',2048:'AMMO',2049:'SBOX',2002:'MGUN',2003:'LAUN',2046:'BROK'}
MANY=('MGUN','LAUN','BROK')                                 # DOOM has them here only for games of more players: we put them all the same
SKILL=2                                                    # 1 easy, 2 medium, 4 hard
def level():                                               # what stands in the level: x, y, angle, kind, zone
  w16=struct.unpack_from;T=W.lump('THINGS');N=W.lump('NODES');nd=[w16('<12h2H',N,i*28) for i in range(len(N)//28)];o=[]
  for i in range(len(T)//10):
    x,y,a,t,f=w16('<5h',T,i*10)
    if t not in TYPES or not f&SKILL or f&16 and TYPES[t] not in MANY: continue
    n=len(nd)-1
    while not n&0x8000:
      q=nd[n];n=q[12+(0 if (y-q[1])*q[2]<(x-q[0])*q[3] else 1)]
    o.append((x,y,a,TYPES[t],n&0x7fff,f>>3&1))                # the last: deaf, waits to see
  return o
MONSTERS=[k for k in('POSS','SPOS','TROO') if any(q[3]==k for q in level())]   # only those of the level: the pictures of one take 30K
OBJECTS=[k for k in OBJECTS if lumps(k)]                   # the first episode alone has no plasma and no BFG
# what flies: the pictures in flight and as they burst, as mind.s and thing.inc count them
FLY=['BAL1','MISL','PLSS','PLSE','BFS1','BFE1','BFE2'];NFLY=[5,4,2,5,2,6,4];BALLT=100
# ---- lives and deaths, from DOOM: letters of the pictures with their tics, 0 = for good, and what is done as it begins
KIND=['POSS','SPOS','TROO','BAR1'];HP=[20,30,60,20];CHANCE=[200,170,200,0];SIZE=[(20,56),(20,56),(20,56),(10,42)]
NONE,PAIN,SCREAM,SLOP,BLAST,VANISH=range(6);DROP={'POSS':'CLIPD','SPOS':'SHOTD'}
_x='O5 P5 Q5 R5 S5 T5 U0'
ACTS=dict(z=PAIN,s=SCREAM,x=SLOP,b=BLAST,v=VANISH)
HURT={'POSS':'G3 G3z','TROO':'H2 H2z'};DIE={'POSS':'H5 I5s J5 K5 L0','TROO':'I8 J8s K6 L6 M0','BAR1':'A5 B5s C5 D10b E10 E0v'};BURST={'POSS':'M5 N5x '+_x,'TROO':'N5 O5x P5 Q5 R5 S5 T5 U0'}
for d in(HURT,DIE,BURST): d['SPOS']=d['POSS']
def sectors():                                             # bank of the lines near a place: what a blast sees through
  M=W.map('E1M1');return M,[(*M['verts'][l[0]],*M['verts'][l[1]],None if l[6]==65535 else [M['sectors'][M['sides'][k][5]] for k in l[5:7]]) for l in M['lines']]
def clear(near,x,y,z,h,bx,by,bz,bh):                       # P_CheckSight: from a body at x,y to a barrel
  e=z+h*3/4;top,low=bz+bh-e,bz-e
  for x1,y1,x2,y2,s in near:
    ex,ey,dx,dy=x2-x1,y2-y1,bx-x,by-y;d=dx*ey-dy*ex
    if not d: continue
    t=((x1-x)*ey-(y1-y)*ex)/d;u=((x1-x)*dy-(y1-y)*dx)/d
    if not(0<t<1 and 0<=u<=1): continue
    if s is None: return False
    low=max(low,(max(q[0] for q in s)-e)/t);top=min(top,(min(q[1] for q in s)-e)/t)
    if top<=low: return False
  return True
def mind(A,M,SS,start,by,OUT):                             # tables for mind.s: where the monsters stand, their pictures, which sectors touch (the noise of a shot goes from one to the other)
  SD=M['sides'];pairs=sorted({tuple(sorted(SD[k][5] for k in l[5:7])) for l in M['lines'] if l[6]!=65535});pairs=[p for p in pairs if p[0]!=p[1]];assert len(pairs)<=256
  assert not any(l[2]&64 for l in M['lines'] if l[6]!=65535),'lines that stop the noise'
  g=by('kzone',[q[4] for q in A])+by('ksec',[SS[q[4]] for q in A])+by('kkind',[KIND.index(q[3]) for q in A])+by('kdeaf',[q[5] for q in A])
  g+=by('kbase',[start[k] for k in KIND[:3]])+by('kfull',HP[:3])+'NPAIR=%d\n'%len(pairs)+by('spa',[p[0] for p in pairs])+by('spb',[p[1] for p in pairs]);open(OUT+'mind.inc','w').write(g)
CELL,CELLS=8,36                                            # the blast on the player: a square of 36 x 36 cells of 8 units around each barrel
def lives(L,NP,NS,start,OUT):
  M,lines=sectors();N=W.lump('NODES');nd=[struct.unpack_from('<12h2H',N,i*28) for i in range(len(N)//28)];SS=open(OUT+'nodes.bin','rb').read()[0xE00:]
  def floor(x,y):
    n=len(nd)-1
    while not n&0x8000: q=nd[n];n=q[12+(0 if (y-q[1])*q[2]<(x-q[0])*q[3] else 1)]
    return M['sectors'][SS[n&0x7fff]][0]
  A=L[NP:NS];bars=[q for q in A if q[3]=='BAR1'];n=len(A);assert n<=16 and len(bars)*n<256 and len(bars)*CELLS**2<=8192
  st=[(0,0,0,0)];S={}
  def add(d,key,k):
    S[key,k]=len(st);v=d[k].split()
    for i,q in enumerate(v): num=''.join(c for c in q[1:] if c.isdigit());st.append((start['BEXP' if k=='BAR1' else k]+ord(q[0])-65,int(num),len(st)+(i+1<len(v) or 0),ACTS.get(q[1+len(num):],0)))
    if d is HURT: st[-1]=(*st[-1][:2],0,st[-1][3])
  for k in KIND[:3]: add(HURT,'hurt',k)
  dead=len(st)
  for k in KIND: add(DIE,'die',k)
  for k in KIND[:3]: add(BURST,'burst',k)
  S['hurt','BAR1']=0;S['burst','BAR1']=S['die','BAR1'];by=lambda name,v:name+': .byte '+','.join(str(int(x)&255) for x in v)+'\n'
  g='S_DIE=%d\n'%dead+by('lsf',[q[0] for q in st])+by('lsm',[q[1] for q in st])+by('lsn',[q[2] for q in st])+by('lsa',[q[3] for q in st])
  g+=by('khp',HP)+by('kchance',CHANCE)+''.join(by('k'+w,[S[w,k] for k in KIND]) for w in('hurt','die','burst'))
  num=lambda q:bars.index(q) if q in bars else 0
  g+=by('mkind',[KIND.index(q[3]) for q in A])+by('mbrow',[num(q)*n for q in A]);hit=[];blast=bytearray()
  for b in bars:
    bz=floor(*b[:2]);near=[l for l in lines if min(l[0],l[2])<b[0]+160 and max(l[0],l[2])>b[0]-160 and min(l[1],l[3])<b[1]+160 and max(l[1],l[3])>b[1]-160]
    for q in A:
      rad,h=SIZE[KIND.index(q[3])];d=max(0,max(abs(q[0]-b[0]),abs(q[1]-b[1]))-rad)
      hit.append(0 if q[3]!='BAR1' or q is b or d>=128 or not clear(near,q[0]+.1,q[1]+.1,floor(*q[:2]),h,b[0],b[1],bz,42) else 128-d)
    for j in range(CELLS):
      for i in range(CELLS):
        x,y=[b[k]+(v-CELLS/2+.5)*CELL+.1 for k,v in((0,i),(1,j))];d=max(0,max(abs(x-b[0]),abs(y-b[1]))-16)
        blast.append(0 if d>=128 or not clear(near,x,y,floor(x,y),56,b[0],b[1],bz,42) else int(128-d))
  mind(A[:sum(q[3] in MONSTERS for q in A)],M,SS,start,by,OUT);g+=by('mblast',hit);open(OUT+'lifeg.inc','w').write(g);open(OUT+'blast.bin','wb').write(blast.ljust(8192,b'\0'))
  c=by('mdrop',[next((i for i,p in enumerate(L[:NP]) if p[3]==DROP.get(q[3]) and p[:2]==q[:2]),255) for q in A])
  for a,v in(('mbx',[q[0]-CELL*CELLS//2 for q in A]),('mby',[q[1]-CELL*CELLS//2 for q in A]),('mbb',[0x8000+num(q)*CELLS**2 for q in A])): c+=by(a+'l',v)+by(a+'h',[x>>8 for x in v])
  open(OUT+'lifec.inc','w').write(c);print(len(st),'states;',n,'things can be hit; blasts on each other',[h for h in hit if h])
NBANK=15                                                   # as in ndoom.cfg
if __name__=='__main__':
  OUT=sys.argv[1].rstrip('/')+'/';os.makedirs(OUT,exist_ok=True);pics=[];first={};banks=[bytearray() for _ in range(NBANK)];where={}
  for d,l in sorted(((pack(l),l) for k in MONSTERS+OBJECTS for l in lumps(k)),key=lambda q:-len(q[0])):   # the large ones first, each in the first bank with room
    i=next((i for i,b in enumerate(banks) if len(b)+len(d)<=8192),None);assert i is not None,'no room for the pictures';where[l]=i,len(banks[i]);banks[i]+=d
  for k in MONSTERS+OBJECTS:
    a=0;first[k]=len(pics)
    for l in lumps(k):
      d=pack(l);assert len(d)<=8192 and d[3]<150;q,ox,_=flatpic(l);u=unpack(d);s=ox&1;assert (u[:,s:s+q.shape[1]]==q).all() and (u>=0).sum()==(q>=0).sum(),l
      i,o=where[l];pics.append((*d[:4],i,o&255,o>>8|0xA0,pal_of(l)));a+=len(d)
    print(k,len(pics)-first[k],'pictures',a,'bytes, palette',FORCE[k])
  data=b''.join(bytes(b).ljust(8192,b'\0') for b in banks);assert len(pics)<256
  fr=bytearray();mir=bytearray();start={}                  # frames: 8 pictures each; which are mirrored, a bit each
  for k in MONSTERS+OBJECTS:
    f=frames(k);start[k]=len(mir)
    for c in sorted(f): fr+=bytes(first[k]+i for i,m in f[c]);mir.append(sum(m<<r for r,(i,m) in enumerate(f[c])))
  assert len(mir)<=128
  PICK=['CLIP','AMMO','SHEL','SBOX','SHOT','STIM','MEDI','BON1','BON2','ARM1','ARM2','CLIPD','SHOTD','MGUN','LAUN','BROK']   # CLIPD and SHOTD: left by the dead
  start['CLIPD'],start['SHOTD']=start['CLIP'],start['SHOT']
  for k in KIND: start.setdefault(k,0)                     # who is not in the level
  things=level();things+=[(*q[:3],DROP[q[3]],q[4],0) for q in things if q[3] in DROP]
  # what can be taken: the order of the tables of get.s
  L=sorted(things,key=lambda q:0 if q[3] in PICK else 1 if q[3] in MONSTERS else 2 if q[3]!='COLU' else 3);NP=sum(q[3] in PICK for q in L);NS=sum(q[3]!='COLU' for q in L);assert len(L)<=BALLT;nxt=[255]*len(L);head=[255]*256
  for i,q in enumerate(L):                                 # monsters move, and what they leave is where they die: not in the lists of the zones
    if q[3] not in MONSTERS and q[3] not in DROP.values(): nxt[i]=head[q[4]];head[q[4]]=i
  pg=lambda v,n=256:bytes(int(x)&255 for x in v).ljust(n,b'\0')
  tab=b''.join(pg([p[k] for p in pics]) for k in range(8))+bytes(fr).ljust(1024,b'\0')+pg(mir,128)+pg(nxt,128)+pg(head)
  for v in([q[0]*4 for q in L],[q[1]*4 for q in L]): tab+=pg(v,128)+pg([x>>8 for x in v],128)
  tab+=pg([start[q[3]] for q in L],BALLT)+pg([(start[k]+i if k in start else start['BAL1']) for k,n in zip(FLY,NFLY) for i in range(n)],128-BALLT)+pg([4-round(q[2]/45)&7 for q in L],128)
  # ---- for taking them: coarse place, place, sector, kind
  SS=open(OUT+'nodes.bin','rb').read()[0xE00:]
  tab+=pg([255 if q[3] in DROP.values() else q[0]+768>>5 for q in L],128)+pg([q[1]+4864>>5 for q in L],128)
  for v in([q[0] for q in L],[q[1] for q in L]): tab+=pg(v,128)+pg([x>>8 for x in v],128)
  tab+=pg([SS[q[4]] for q in L],128)+pg([PICK.index(q[3]) for q in L[:NP]],128);assert len(tab)<=8192
  open(OUT+'things.inc','w').write('NPICK=%d\nNSHOOT=%d\nNW=%d\nNTH=%d\nBALLT=%d\n'%(NP,NS,sum(q[3] in MONSTERS for q in L),len(L),BALLT));print(NP,'of',len(L),'things can be taken')   # first the ones to take, then the ones a shot can hit
  lives(L,NP,NS,start,OUT)
  # ---- for the drawing. A byte of a picture -> its two bits in place, for column 0-3 (64 each) and half (a page each); then all but them; then which they are
  half=lambda v,h:(v>>2*h&3,v>>4+h&1);T=[[],[],[]]
  for h in(0,1):
    for c in range(4):
      for v in range(64):
        n,s=half(v,h);m=s*3<<6-2*c;T[0].append(n*s<<6-2*c);T[1].append(255^m);T[2].append(m)
  out=b''.join(map(bytes,T))+bytes(sum(b>>k&3>0 for k in(0,2,4,6)) for b in range(256))
  DK=[0,1,2,1]
  dark=bytes((half(v,h)[0]and DK[half(v,h)[0]])*half(v,h)[1]<<6-2*c for h in(0,1) for c in range(4) for v in range(64))   # in the dark only the light grey goes down: orange turned into grey
  Q=[X.lab(X.lin([X.RGB[n] for n in p])) for p in X.PAL]    # four pixels of a palette with the colours of another one: from * 4 + to
  for a in range(4):
    for b in range(4):
      m=[int(((Q[a][c]-Q[b])**2).sum(1).argmin()) for c in range(4)];out+=bytes(sum(m[v>>k&3]<<k for k in(0,2,4,6)) for v in range(256))
  out+=dark
  open(OUT+'things.bin','wb').write(data);open(OUT+'thingtab.bin','wb').write(tab);open(OUT+'thinglut.bin','wb').write(out)
  print(len(data),'bytes =',-(-len(data)//8192),'banks; tables',len(tab),len(out),'|',len(L),'things in the level')
