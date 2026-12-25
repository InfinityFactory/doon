# The weapons in the hand, as sprites of the NES. For each one: its tiles, its four palettes, and for each picture where the sprites go.
# gunchr.bin: 8K of tiles, pistol and shotgun. gunb.bin, gunc.bin: 8K each, tiles and lists of the others. guns.inc: the tables; the lists of the first two.
# usage: python3 tools/guns.py <output folder> [preview.png]
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys,os,math
sys.path.insert(0,os.path.dirname(__file__))
import pixels as X
from PIL import Image
W,P,RGB=X.W,X.P,X.RGB
BOTTOM=144;MID=128                                         # first line under the view, middle of the screen
# name: pictures of DOOM, the last one in front; how large across and down; place on the screen of a point of DOOM's screen (320 x 200, view to line 168)
PI=48/57
pist=lambda x,y:(104+(x-126)*PI,96+(y-106)*PI)
def shot(sx,sy): return lambda x,y:(MID+(x-160)*sx,BOTTOM+(y-168)*sy)
TAN=(15,7,23,55)
# the sets: lumps the weapon needs, scale, place, palettes of the sprites, pictures. The first set is there from the start, and its second half stays: the others only take the first one
SETS=[('PISTOL',(PI,PI),pist,X.SP,[('PISTOL',['PISGA0']),('PISTOLF',['PISGB0','PISFA0']),('PISTOLB',['PISGB0']),('PISTOLC',['PISGC0'])]),
 ('SHOTG',(.70,.76),None,X.SP,[('SHOTG',['SHTGA0']),('SHOTGF',['SHTGA0','SHTFA0']),('SHOTGG',['SHTGA0','SHTFB0']),('SHOTGB',['SHTGB0']),('SHOTGC',['SHTGC0']),('SHOTGD',['SHTGD0'])]),
 ('CHAIN',(.64,.72),None,[(15,15,0,16),(15,0,16,48),(15,6,22,40),(15,22,40,48)],[('CHAIN',['CHGGA0']),('CHAINF',['CHGGA0','CHGFA0']),('CHAING',['CHGGB0','CHGFB0'])]),
 ('LAUNCH',(.70,.76),None,[(15,15,0,16),(15,15,6,22),(15,6,22,40),(15,22,40,48)],[('LAUNCH',['MISGA0']),('LAUNCHF',['MISGB0','MISFA0']),('LAUNCHG',['MISGB0','MISFB0']),('LAUNCHH',['MISGB0','MISFC0']),('LAUNCHI',['MISGB0','MISFD0']),('LAUNCHB',['MISGB0'])]),
 ('PLASMA',(.70,.76),None,[(15,15,0,16),TAN,(15,2,33,48),(15,0,16,48)],[('PLASMA',['PLSGA0']),('PLASMAF',['PLSGA0','PLSFA0']),('PLASMAG',['PLSGA0','PLSFB0']),('PLASMAB',['PLSGB0'])]),
 ('BFG',(.54,.66),None,[(15,15,0,16),(15,0,16,48),(15,10,42,57),(15,42,57,48)],[('BFG',['BFGGA0']),('BFGF',['BFGGB0','BFGFA0']),('BFGG',['BFGGB0','BFGFB0']),('BFGB',['BFGGB0'])])]
# where metal meets flame or skin in 8 x 16 points and one palette spoils the other: palette of the metal, and those for what lies over it in a sprite more
MEET={('BFGG',153,112):(2,()),('LAUNCHG',120,112):(0,()),('LAUNCHG',128,112):(0,(1,2,3)),('LAUNCHG',136,112):(0,()),
 ('PISTOL',119,112):(1,(0,)),('PISTOL',127,112):(1,(0,)),('PISTOL',135,112):(1,(0,)),('PISTOLF',118,96):(1,(0,)),('PISTOLB',118,96):(1,(0,)),('PISTOLC',115,96):(1,(0,)),
 ('PISTOLF',120,80):(1,(0,)),('PISTOLF',128,80):(1,(0,)),('PISTOLF',136,80):(1,(0,))}   # the dark metal around the flash
GAIN={'PISG':1.35,'SHTG':1.55,'PISF':1.1,'SHTF':1.1,'CHGG':1.45,'MISG':1.45,'PLSG':1.5,'BFGG':1.15,'CHGF':1.1,'MISF':1.1,'PLSF':1.1,'BFGF':1.1}
def compose(names,sc,at):
  o=Image.new('RGBA',(256,240))
  for n in names:
    t,ox,oy=W.patch(n);g=Image.new('RGBA',(len(t[0]),len(t)));k=GAIN[n[:4]]
    for y,r in enumerate(t):
      for x,c in enumerate(r):
        if c is not None: g.putpixel((x,y),tuple(min(255,int(v*k)) for v in P[c])+(255,))
    x,y=at(-ox,-oy);g=g.resize((round(len(t[0])*sc[0]),round(len(t)*sc[1])),Image.LANCZOS);l=Image.new('RGBA',o.size);l.paste(g,(round(x),round(y)))
    a=l.getchannel('A').point(lambda v:255*(v>127));l.putalpha(a);o.paste(l,(0,0),a)
  return o
def planes(o): return b''.join(bytes(sum((o[(r+y)*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8)) for r in(0,8) for b in(0,1))
def quant(im,x0,y0,SP,new,pals=None):                                # 8 x 16 points in the best palette. Metal stays grey: a tint where there is none counts as an error, and so the other way
  px=[im.getpixel((x0+x,y0+y)) for y in range(16) for x in range(8)];see=[c for c in px if c[3]>127]
  if SP[1]==TAN and sum(c[0]-c[2]>30 for c in see)*4>3*len(see):   # gold and skin of the plasma gun: by the light alone
    l=[.3*c[0]+.6*c[1]+.1*c[2] for c in px];return 1,planes([0 if c[3]<128 else 1 if v<95 else 2 if v<150 else 3 for c,v in zip(px,l)])
  # the new ones have palettes of their own, and there a tint counts more than the light: a body does not turn grey when it fires
  tint=(lambda c,q:1.6*((c[0]-c[2]-q[0]+q[2])**2+(c[1]-(c[0]+c[2])/2-q[1]+(q[0]+q[2])/2)**2)) if new else lambda c,q:.5*((c[0]-c[2])-(q[0]-q[2]))**2
  best=None
  for n,pal in enumerate(SP):
    if pals and n not in pals: continue
    e=0;o=[]
    for c in px:
      if c[3]<128: o.append(0);continue
      d=[.3*(c[0]-q[0])**2+.5*(c[1]-q[1])**2+.25*(c[2]-q[2])**2+tint(c,q) for q in(RGB[z] for z in pal[1:])];m=min(d);e+=m;o.append(1+d.index(m))
    if best is None or e<best[0]: best=(e,n,o)
  _,n,o=best;return n,planes(o)
def meet(im,x,y,SP,metal,over):
  if not over: return [(x,y)+quant(im,x,y,SP,True,(metal,))]
  a,b=[im.crop((x,y,x+8,y+16)) for _ in range(2)]
  for j in range(16):
    for i in range(8): c=a.getpixel((i,j));(a if c[0]-c[2]>40 else b).putpixel((i,j),(0,0,0,0))
  return [(x,y)+quant(b,0,0,SP,True,over),(x,y)+quant(a,0,0,SP,True,(metal,))]
def sprites(im,SP,new,name=''):                                    # rows of 16 lines from the bottom of the view up, each with its own first column: as few sprites as it can
  o=[]
  for y in range(BOTTOM-16,0,-16):
    solid=[any(im.getpixel((x,y+j))[3]>127 for j in range(16)) for x in range(256)];best=None
    for f in range(8):
      c=[x for x in range(f,248,8) if any(solid[x:x+8])]
      if best is None or len(c)<len(best): best=c
    if len(best)>8:                                        # the console shows eight in a line: the ones with fewer points go
      n=lambda x:sum(im.getpixel((x+i,y+j))[3]>127 for i in range(8) for j in range(16))
      while len(best)>8: d=min((best[0],best[-1]),key=n);print('  row',y,'loses',n(d),'points');best.remove(d)
    k=len(o)
    for x in best: o+=meet(im,x,y,SP,*MEET[name,x,y]) if (name,x,y) in MEET else [(x,y)+quant(im,x,y,SP,new)]
    assert len(o)-k<=8,(name,y)
  return o
def main(out,preview=None):
  have=[all(W.has(n) for _,q in s[4] for n in q) for s in SETS]   # the first episode alone has no plasma and no BFG: they look like the pistol, and nobody can have them
  names,lists,groups=[],[],[]                              # a group: tiles together. Pistol and shotgun share theirs
  for w,(name,sc,at,SP,pics) in enumerate(SETS):
    g=0 if w<2 else w-1
    if g==len(groups): groups.append([])
    tiles=groups[g]
    for n,q in pics:
      L=[]
      if have[w]:
        for x,y,p,t in sprites(compose(q,sc,at or shot(*sc)),SP,w>1,n):
          if t not in tiles: tiles.append(t)
          L.append((x,y,p,tiles.index(t)))
      assert len(L)<=64,n;names.append(n);lists.append((w,L));print(n,len(L),'sprites')
  print([len(g) for g in groups],'tiles, of 256 the first and 128 the others');assert len(groups[0])<=256 and all(len(g)<=128 for g in groups[1:])
  # tile number: bit 0 = which bank of the console, the others = the place in it. The new ones stay in the first bank
  chr_=[bytearray(4096),bytearray(4096)]
  for i,t in enumerate(groups[0]): chr_[i&1][(i>>1)*32:(i>>1)*32+32]=t
  open(out+'/gunchr.bin','wb').write(b''.join(chr_))
  num=lambda w,t:(t>>1)*2|(t&1) if w<2 else t*2
  entry=lambda w,L:b''.join(bytes((y-1,num(w,t),p,x)) for x,y,p,t in L)
  # two banks of 8K, tiles from the start of a page: launcher and plasma; chain gun, BFG and all the lists
  banks=[bytearray(),bytearray()];put=[('GCHRB',0x80,16)]*2+[None]*4;where={}
  for w,b in((3,0),(4,0),(2,1),(5,1)):
    t=b''.join(groups[w-1]);n=-(-len(t)//256);put[w]=(('GUNBB','GUNCB')[b],0x80+len(banks[b])//256,n);banks[b]+=t.ljust(n*256,b'\0')
  for i,(w,L) in enumerate(lists):
    if w>1: where[i]=0x8000+len(banks[1]);banks[1]+=entry(w,L)
  print('banks',[len(b) for b in banks]);assert max(map(len,banks))<=8192
  for b,n in zip(banks,('gunb','gunc')): open(out+'/%s.bin'%n,'wb').write(b.ljust(8192,b'\0'))
  with open(out+'/guns.inc','w') as f:
    f.write('; made by tools/guns.py: for each picture, sprites as line - 1, tile, palette, column\n')
    for i,n in enumerate(names): f.write('GP_%s=%d\n'%(n,i))
    at=['gp%d'%i if i not in where else '$%04X'%where[i] for i in range(len(lists))]
    f.write('gpl: .lobytes '+','.join(at)+'\ngph: .hibytes '+','.join(at)+'\ngpn: .byte '+','.join(str(4*len(L)&255) for w,L in lists)+'\ngpk: .byte '+','.join('GUNCB' if i in where else 'GUNB' for i in range(len(lists)))+'\n')
    f.write('; for each weapon: bank, first page and pages of its tiles\nggb: .byte '+','.join(q[0] for q in put)+'\nggp: .byte '+','.join(str(q[1]) for q in put)+'\nggn: .byte '+','.join(str(q[2]) for q in put)+'\nHAVE=%d\n'%sum(have[w]<<w-1 for w in range(1,6)))
    for i,(w,L) in enumerate(lists):
      if w<2: f.write('gp%d:\n'%i+''.join(' .byte %d,%d,%d,%d\n'%tuple(entry(w,L)[k:k+4]) for k in range(0,4*len(L),4)))
  open(out+'/gunpal.inc','w').write('; made by tools/guns.py: colours of the sprites, for each weapon\n'+''.join(' .byte '+','.join(str(c) for p in s[3] for c in p)+'\n' for s in SETS))
  if preview:
    o=Image.new('RGB',(5*212,(len(lists)+4)//5*132))
    for i,(w,L) in enumerate(lists):
      s=Image.new('RGB',(256,240),(58,44,30));SP=SETS[w][3];tiles=groups[0 if w<2 else w-1]
      for x,y,p,t in L:
        d=tiles[t]
        for j in range(16):
          for k in range(8):
            c=(d[(j&8)*2+(j&7)]>>7-k&1)|(d[(j&8)*2+(j&7)+8]>>7-k&1)*2
            if c: s.putpixel((x+k,y+j),RGB[SP[p][c]])
      o.paste(s.crop((24,16,232,144)),(i%5*212+2,i//5*132+2))
    o.resize((o.width*3//2,o.height*3//2),0).save(preview)
if __name__=='__main__': main(*sys.argv[1:3])
