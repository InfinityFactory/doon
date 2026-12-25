# Data for the engine: map with its real lines, pictures of the walls, table of colours.
# Everything comes from the player's own copy of DOOM. usage: python3 tools/pixels.py <output folder>
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys,os,math,struct
import numpy as np
from PIL import Image
sys.path.insert(0,os.path.dirname(__file__))
from wad import Wad,mine
from nescolors import RGB
RGB=list(RGB);RGB[15]=(0,0,0);RGB[16]=(188,188,188)
W=Wad(mine());P=W.palette();M=W.map('E1M1');V=M['verts'];SD=M['sides'];S=M['sectors'];L=M['lines']
PAL=[(15,0,0x17,16),(15,0,16,0x20),(15,0,2,0x0A),(15,0,6,0x37)]   # walls; greys and sky; blue and slime; red and skin (monsters). Dark grey everywhere: no wrong squares at the edges
DOTS=[[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]]
BAY=DOTS
LV=[.29,.50,.73,.97]                                       # levels of light, as parts of the full one
G=1.6                                                      # how the eye sums the dots: 2.2 from far away, 1 = as numbers
lin=lambda c:(np.asarray(c,float)/255)**G
def lab(l):                                                # Oklab: distances like the eye's
  l=np.maximum(0,l)**(2.2/G)
  return np.cbrt(l@np.array([[.4122,.2119,.0883],[.5363,.6807,.2817],[.0514,.1074,.6300]]))@np.array([[.2105,1.9780,.0259],[.7936,-2.4286,.7828],[-.0041,.4506,-.8087]])
def lit(c,l,sat):                                          # a television is brighter than a monitor; tints a little stronger
  v=np.minimum(1,1.12*(c*l/255)**.70);g=(v@[.3,.59,.11])[:,None];return np.clip(g+(v-g)*sat,0,1)**G
MIX=np.array([(16-a-b-c,a,b,c) for a in range(17) for b in range(17-a) for c in range(17-a-b)]);MIX=MIX[(MIX>0).sum(1)<4]
def match(pal,T,flat):                                     # for each colour the best mixture of up to 3 colours of pal, in 16ths -> error, mixture
  f=MIX/16;q=lin([RGB[n] for n in pal]);m=lab(f@q);Q=lab(q);v=f@Q**2-(f@Q)**2;t=lab(T)
  cw=np.where(np.hypot(t[:,1],t[:,2])<.02,6,np.where(flat,1,.3))[:,None]    # dots of another tint: ugly on grey, hardly seen on colours
  e=((t[:,None]-m[None])**2*[1,1.8**2,1.8**2]).sum(2)+np.where(flat,.2,.04)[:,None]*(v[:,0][None]+cw*v[:,1:].sum(1)[None])
  k=MIX.max(1);e[flat]+=((k>10)&(k<16)&(m[:,0]>Q[MIX.argmax(1),0]))*9.   # no thin light dots on floors and ceilings
  i=e.argmin(1);return e[np.arange(len(T)),i],MIX[i]
def doom(L,t): return (32-max(0,min(31,(15-(L>>4))*4-min(47,int(2560/max(t,1)))//2)))/32   # the light of DOOM: zone, distance
lev=lambda f:min(range(4),key=lambda i:abs(math.log(max(f,.05)/LV[i])))
# ---- pictures: columns of 256 rows, one every 2 units
names=sorted({n for s in SD for n in s[2:5] if n!='-'});TX={n:W.texture(n) for n in names+['SKY1']}
flats=sorted({f for s in S for f in s[2:4]}-{'F_SKY1'})
def colours():                                             # the 64 colours; every picture in those colours, one column every 2 units
  pal=np.array(P,float);pics={}
  for n,t in TX.items(): a=lin(pal[np.array(t)]);w=a.shape[1]//2*2;pics[n]=(a[:,:w:2]+a[:,1:w:2])/2
  area={}                                                  # how much of the level each picture covers
  for l in L:
    n=math.hypot(V[l[0]][0]-V[l[1]][0],V[l[0]][1]-V[l[1]][1])
    for s,b in((l[5],l[6]),(l[6],l[5])):
      if s==65535: continue
      A=S[SD[s][5]];q=[(SD[s][4],A[1]-A[0])]
      if b!=65535: B=S[SD[b][5]];q+=[(SD[s][2],A[1]-B[1]),(SD[s][3],B[0]-A[0])]
      for t,h in q:
        if t!='-' and h>0: area[t]=area.get(t,0)+n*h
  X,K=[],[]
  for n,p in pics.items(): u,c=np.unique((p.reshape(-1,3)**(1/G)*63).round().astype(int),axis=0,return_counts=True);X.append((u/63)**G);K.append(c/c.sum()*(area.get(n,0)+60000)**.7)
  X=np.concatenate(X);K=np.concatenate(K);fl=[lin(pal[np.array(W.flat(f))]).mean((0,1)) for f in flats];pl=[];d2=lambda a,b:((lab(a)-lab(b))**2).sum()
  for f in fl:
    if all(d2(f,g)>.0004 for g in pl): pl.append(f)
  pl=pl[:16];NT=64-len(pl);Y=lab(X);C=[np.average(Y,axis=0,weights=K)]
  for _ in range(NT-1): d=np.min([((Y-c)**2).sum(1) for c in C],0)*K**.5;C.append(Y[d.argmax()])
  C=np.array(C);who=lambda C:((Y[:,None]-C[None])**2).sum(2).argmin(1)
  for _ in range(40):
    a=who(C)
    for i in range(NT):
      if (a==i).any(): C[i]=np.average(Y[a==i],axis=0,weights=K[a==i])
  a=who(C);c64=np.array([np.average(X[a==i],axis=0,weights=K[a==i]) if (a==i).any() else X[0] for i in range(NT)]+pl);lc=lab(c64[:NT])
  c64=255*c64**(1/G);f=c64[NT:];c64[NT:]=np.where(np.ptp(f,axis=1)[:,None]<16,(f@[.3,.59,.11])[:,None],f)   # greyish floors: grey
  return c64,NT,{n:((lab(p)[:,:,None]-lc)**2).sum(3).argmin(2) for n,p in pics.items()},{f:NT+int(np.argmin([d2(c,g) for g in pl])) for f,c in zip(flats,fl)}
C64,NT,PIC,FI=colours()
LIT=np.concatenate([np.concatenate([lit(C64[:NT],l,1.2),lit(C64[NT:]*.85,l,1.1)]) for l in LV])
ERR,CNT=zip(*[match(p,LIT,np.tile(np.arange(64)>=NT,4)) for p in PAL]);ERR=np.array(ERR).reshape(4,4,64)
ERR[3]=match((15,0,6,0x17),LIT,np.tile(np.arange(64)>=NT,4))[0].reshape(4,64)   # which palette for walls and floors: chosen as if the last one had no skin, or brown walls would take it
TP={n:int(np.einsum('l,plc,c->p',(0,0,0,1) if n=='SKY1' else (.25,.35,.3,.1),ERR,np.bincount(t.ravel(),minlength=64)).argmin()) for n,t in PIC.items()}
if 'EXITSIGN' in TP: TP['EXITSIGN']=0                      # with skin in the red palette its letters are lost: the orange of the walls
FP=ERR.argmin(0);b=ERR[:3].argmin(0);r=C64[:,0]<2*C64[:,1];FP[:,NT:]=np.where(r,b,FP)[:,NT:]   # the red palette only for red floors: dark browns look red with it
TAB=np.zeros((4,4,4,4,64),int)                             # palette, line & 3, pixel & 3, light, colour -> 0-3
for p in range(4):
  q=np.argsort(lab(lin([RGB[n] for n in PAL[p]]))[:,0]);cum=np.cumsum(CNT[p][:,q],1)   # from dark to light
  for y in range(4):
    for x in range(4): TAB[p,y,x]=q[(BAY[y][x]>=cum).sum(1)].reshape(4,64)
SP=[(15,0x07,0x17,0x37),(15,15,0,16),(15,0x16,0x28,0x30),(15,15,0x07,0x17)]   # sprites, the weapon (guns.py): skin, metal, flame, wood
if __name__=='__main__':
  OUT=sys.argv[1].rstrip('/')+'/';os.makedirs(OUT,exist_ok=True)
  def save(n,b,size=None): b=bytes(b);assert size is None or len(b)<=size,(n,len(b));open(OUT+n,'wb').write(b.ljust(size or 0,b'\0'))
  lo=lambda a:bytes(v&255 for v in a);hi=lambda a:bytes(v>>8&255 for v in a);w16=lambda *a:struct.pack('<%dH'%len(a),*[v&65535 for v in a])
  page=lambda b:bytes(b).ljust(256,b'\0')
  # ---- pictures
  tex=bytearray();ids=names+['SKY1'];start=[];mask=[];seen={}
  for n in ids:
    t=PIC[n];H,w=t.shape;w*=2;c=64 if w<256 else 128;start.append(len(tex)//256);mask.append(c-1)
    for x in range(c): tex+=bytes(int(t[r%H,x*2%w//2]) for r in range(256))
  NB=-(-len(tex)//8192);assert NB<=74;save('tex.bin',tex,74*8192)
  # ---- table: palette, pixel & 3, light (the page), line & 3 -> the two bits of the pixel, already in place
  lut=bytearray()
  for p in range(4):
    for x in range(4):
      for l in range(4):
        for y in range(4):
          for c in range(64): lut.append(int(TAB[p,y,x,l,c])<<(6-2*x))
  # pixels one wide: the image is made twice, first the left halves of the columns and then the right ones, each with its table
  fine=[[int(TAB[p,y,2*x+k&3,l,c])<<(6-2*x) for p in range(4) for x in range(4) for l in range(4) for y in range(4) for c in range(64)] for k in(0,1)]
  save('lutf.bin',fine[0]+fine[1])
  # floors and ceilings, four pixels at once: palette, light, colour (the last 16) -> the byte of each line, then its two planes
  assert NT>=48;four=[[0]*256 for _ in range(4)]
  for y in range(4):
    for i in range(256):
      for x in range(4): four[y][i]|=lut[(i>>6)*4096+x*1024+(i>>4&3)*256+y*64+48+(i&15)]
  fours=[[sum(t[(i>>6)*4096+x*1024+(i>>4&3)*256+y*64+48+(i&15)] for x in range(4)) for y in range(4) for i in range(256)] for t in fine]
  save('fours.bin',sum(four,[])+fours[0]+fours[1],8192)      # the first quarter is for images with pixels two wide
  save('tilef.bin',[sum((int(TAB[i>>6,y,x&3,i>>4&3,48+(i&15)])>>k&1)<<7-x for x in range(8)) for y in range(4) for k in(0,1) for i in range(256)])
  save('fpt.bin',[int(FP[l][c]) for l in range(4) for c in range(64)])
  # ---- tables of the geometry: reciprocals, light, quarter of sine, columns of the sky
  T=[round(27262976/m) for m in range(512,1024)];R=[min(65535,round(2**25/m)) for m in range(512,1024)]
  lights=sorted({s[4] for s in S});assert len(lights)<=8
  LT=[lev(doom(l,max(80,104*(h+.5)))*k)<<6 for k in(1,.93) for l in lights+[255]*(8-len(lights)) for h in range(64)]
  save('geo.bin',lo(T)+hi(T)+lo(R)+hi(R)+bytes(LT)+bytes(min(255,round(256*(128/(64+i/4+.125)-1))) for i in range(256))
    +bytes(min(255,round(256*math.sin(i*math.pi/512))) for i in range(256))+page(round(-math.atan((x-51.5)/52)*256/math.pi)&127 for x in range(104)))
  # ---- segments with their vertices, sides
  seg=[struct.unpack_from('<4Hhh',W.lump('SEGS'),i*12) for i in range(732)]      # v1, v2, angle, line, side, offset
  out=bytearray()
  for a,b,_,l,s,o in seg:
    sd=L[l][5+(s&1)];n=round(math.hypot(V[a][0]-V[b][0],V[a][1]-V[b][1]));dx,dy=V[b][0]-V[a][0],V[b][1]-V[a][1]
    see=0 if dx and dy else 0x10 if dy>0 else 0x20 if dy<0 else 0x40 if dx>0 else 0x30     # seen only from: greater x, less x, less y, greater y
    out+=bytes([a&255,b&255,sd&255,a>>8|b>>8<<1|sd>>8<<2|see])+w16(o+SD[sd][0],n)
  assert len(V)<=468;save('segs.bin',b''.join(f([v[k]*4 for v in V]).ljust(468,b'\0') for k in(0,1) for f in(lo,hi))+out,8192)
  side=bytearray();owner={}
  for l in L:
    for k in(5,6):
      if l[k]!=65535: owner[l[k]]=(l,l[11-k])
  for i,(xo,yo,up,low,mid,fs) in enumerate(SD):
    l,back=owner[i];bs=SD[back][5] if back!=65535 else 255;F=0;q=[]
    x1,y1=V[l[0]];x2,y2=V[l[1]]
    if abs(x1-x2)<=abs(y1-y2): F|=1                         # darker walls
    for k,(n,top) in enumerate(((up,l[2]&8),(low,not l[2]&16),(mid,not l[2]&16))):
      if n=='-': q+=[0,0];continue
      H=len(TX[n]);c=yo
      if k==0: F|=0 if top else 2;c+=0 if top else H        # hangs from the ceiling, or stands on the opening
      if k==1: F|=4 if top else 0                           # from the top of the step, or from the ceiling
      if k==2: F|=0 if top else 8;c+=0 if top else H
      if 256%H: c%=H
      q+=[ids.index(n),c&255]
    side+=bytes([fs,bs,F])+bytes(q)+b'\0\0\0'
  save('sides.bin',side,8192)
  # ---- nodes, subsectors
  nd=[struct.unpack_from('<12h2H',W.lump('NODES'),i*28) for i in range(236)];ss=[struct.unpack_from('<2H',W.lump('SSECTORS'),i*4) for i in range(237)]
  kind=lambda n:(2 if n[3]>0 else 3) if n[2]==0 else (0 if n[2]>0 else 1) if n[3]==0 else 4
  col=lambda k:lo([n[k] for n in nd]).ljust(256,b'\0')+hi([n[k] for n in nd]).ljust(256,b'\0')
  sec=[SD[L[seg[f][3]][5+(seg[f][4]&1)]][5] for c,f in ss]
  sub={}
  def leaves(n):
    if n&0x8000: return {n&0x7fff}
    if n not in sub: sub[n]=leaves(nd[n][12])|leaves(nd[n][13])
    return sub[n]
  def box(zs):                                              # around the walls of some subsectors, by 32 units: greatest x, 255 - least x, the same for y
    q=[[V[v] for z in zz for w in seg[ss[z][1]:ss[z][1]+ss[z][0]] for v in w[:2]] for zz in zs]
    return b''.join(page(f(k,o,g) for g in q) for k,o in((0,768),(1,4864)) for f in(lambda k,o,g:-(-(max(v[k] for v in g)+o)//32),lambda k,o,g:255-(min(v[k] for v in g)+o)//32))
  save('nodes.bin',b''.join(col(k) for k in range(4))+page(n[12]&255 for n in nd)+page(n[13]&255 for n in nd)+page(kind(n)|(n[12]>>15)<<7|(n[13]>>15)<<6 for n in nd)
    +page(c for c,f in ss)+page((0xc000+1872+f*8)&255 for c,f in ss)+page((0xc000+1872+f*8)>>8 for c,f in ss)+page(sec)+box([leaves(i) for i in range(236)])+box([{i} for i in range(237)]),8192)
  # ---- which subsectors can be seen from each: rays from many places, blocked only by whole walls
  def where(x,y):
    n=235
    while 1:
      a,b,dx,dy=nd[n][:4];n=nd[n][12+(0 if (y-b)*dx<(x-a)*dy else 1)]
      if n&0x8000: return n&0x7fff
  f=OUT+'pvs.npy'
  if os.path.exists(f): vis=np.load(f)
  else:
    SG=np.array([(*V[s[0]],*V[s[1]]) for s in seg],float);one=np.array([L[s[3]][6]==65535 for s in seg]);own=np.zeros(732,int)
    for i,(c,b) in enumerate(ss): own[b:b+c]=i
    pts=[(x,y) for x in range(-760,3810,48) for y in range(-4860,-2040,48)]
    for a,b,_,l,s,_ in seg:
      (x1,y1),(x2,y2)=V[a],V[b];n=math.hypot(x2-x1,y2-y1) or 1
      for t in(.05,.5,.95):
        for d in(3,17): pts.append((x1+(x2-x1)*t+(y2-y1)/n*d,y1+(y2-y1)*t-(x2-x1)/n*d))
    A=(np.arange(480)+.37)*2*np.pi/480;D=np.stack([np.cos(A),np.sin(A)],1);vis=np.eye(237,dtype=bool)
    ex,ey=SG[:,2]-SG[:,0],SG[:,3]-SG[:,1];den=D[:,:1]*ey-D[:,1:]*ex;den[abs(den)<1e-9]=1e-9
    for x,y in pts:
      ax,ay=SG[:,0]-x,SG[:,1]-y;t=(ax*ey-ay*ex)/den;s=(ax*D[:,1:]-ay*D[:,:1])/den;ok=(t>0)&(s>=-.002)&(s<=1.002)
      wall=np.where(ok&one,t,1e9).min(1)
      if (wall>1e8).mean()>.01: continue                    # outside of the level
      vis[where(x,y),own[(ok&(t<=wall[:,None]+.01)).any(0)]]=1
    np.save(f,vis)
  leaves(235);pv=bytearray()
  for i in range(237):
    v=set(np.nonzero(vis[i])[0]);r=bytearray(64)
    for n in range(236):
      if sub[n]&v: r[n>>3]|=1<<(n&7)
    for n in v: r[32+(n>>3)]|=1<<(n&7)
    pv+=r
  save('pvs.bin',pv,16384);print('subsectors seen from each: mean %.0f most %d of 237'%(vis.sum(1).mean(),vis.sum(1).max()))
  # ---- sectors: heights, colours of floor and ceiling (255 sky), light
  fl=lambda f,l:255 if f=='F_SKY1' else lev(doom(l,90))<<6|FI[f]
  save('sectors.bin',b''.join(x.ljust(128,b'\0') for x in(lo([s[0] for s in S]),hi([s[0] for s in S]),lo([s[1] for s in S]),hi([s[1] for s in S]),bytes(fl(s[2],s[4]) for s in S),bytes(fl(s[3],s[4]) for s in S),bytes(lights.index(s[4]) for s in S))))
  # pictures of the floors, 32 x 32 of 2 units, one to a bank: the row is the page, and in it the columns come eight times over. And which one each sector has
  fn=sorted({s[2] for s in S}-{'F_SKY1'});assert len(fn)==11;fb=b'';pal=np.array(P,float);lc=lab(lin(C64[:NT]))
  for i,n in enumerate(fn):
    a=((lab(lin(pal[np.array(W.flat(n))]).reshape(32,2,32,2,3).mean((1,3)))[:,:,None]-lc)**2).sum(3).argmin(2)
    fb+=b''.join(bytes(int(v) for v in a[r])*8 for r in range(32))
  save('flats.bin',fb);save('sflat.bin',[fn.index(s[2]) for s in S])
  q=[min(65535,round(104*128/181*256/(n+.5))) for n in range(64)];save('frow.bin',lo(q)+hi(q))      # distance of a line of the floor for each unit of height
  # ---- lines to walk against, in squares of 128 units; what moves
  nb=lambda s:[SD[l[11-k]][5] for l in L for k in(5,6) if l[6]!=65535 and SD[l[k]][5]==s and SD[l[11-k]][5]!=s]
  mv=[];act={}
  for i,l in enumerate(L):
    if l[3]==1:
      s=SD[l[6]][5]
      if s not in [m[0] for m in mv]: mv.append((s,1,S[s][1],min(S[k][1] for k in nb(s))-4,5,64))   # sector, ceiling?, home, target, speed, wait
      act[i]=0x40|[m[0] for m in mv].index(s)
    if l[3] in(88,36):
      s=next(k for k,z in enumerate(S) if z[6]==l[4]);h=[S[k][0] for k in nb(s)]
      mv.append((s,0,S[s][0],min(h) if l[3]==88 else max(h)+8,8,45 if l[3]==88 else 0));act[i]=0x80|len(mv)-1
    if l[3]==11: act[i]=0x40|0x3f
  print('moving',mv);cen=[]
  for m in mv:
    p=[V[v] for l in L for k in(5,6) if l[k]!=65535 and SD[l[k]][5]==m[0] for v in l[:2]];cen.append((sum(x for x,_ in p)//len(p),sum(y for _,y in p)//len(p)))
  save('movers.bin',b''.join(bytes(x).ljust(8,b'\0') for x in([m[0] for m in mv],[m[1] for m in mv],lo([m[2] for m in mv]),hi([m[2] for m in mv]),lo([m[3] for m in mv]),hi([m[3] for m in mv]),[m[4] for m in mv],[m[5] for m in mv],lo([c[0] for c in cen]),hi([c[0] for c in cen]),lo([c[1] for c in cen]),hi([c[1] for c in cen]))))
  ln=bytearray()
  for i,l in enumerate(L):
    (x1,y1),(x2,y2)=V[l[0]],V[l[1]];k=0 if y1==y2 or x1==x2 else 1 if (x2-x1)*(y2-y1)>0 else 2
    ln+=w16(min(x1,x2),max(x1,x2),min(y1,y2),max(y1,y2))+bytes([k|(0x80 if l[6]==65535 or l[2]&1 else 0)|(0x40 if l[2]&2 else 0),SD[l[5]][5],SD[l[6]][5] if l[6]!=65535 else 255,act.get(i,0)])
  save('lines.bin',ln,8192);cells=[];CX,CY=36,23;lists=bytearray();ptr=[]
  for cy in range(CY):
    for cx in range(CX):
      x0,y0=-768+cx*128-17,-4864+cy*128-17;x1,y1=x0+162,y0+162;ptr.append(0x8000+2*CX*CY+len(lists))
      for i,l in enumerate(L):
        (ax,ay),(bx,by)=V[l[0]],V[l[1]]
        if max(ax,bx)<x0 or min(ax,bx)>x1 or max(ay,by)<y0 or min(ay,by)>y1: continue
        e=[(by-ay)*(x-ax)-(bx-ax)*(y-ay) for x in(x0,x1) for y in(y0,y1)]
        if min(e)<=0<=max(e): lists+=w16(0xc000+i*12)
      lists+=b'\0\0'
  save('blocks.bin',lo(ptr)+hi(ptr)+lists,8192)
  x,y,a=M['things'][0][:3];sx,sy,sa=[(x,y,a)][0]
  open(OUT+'sizes.inc','w').write('SKYT=%d\nSTARTX4=%d\nSTARTY4=%d\nSTARTA=%d\nNMOVE=%d\nCELLSX=%d\nCELLS=%d\n'%(len(ids)-1,sx&65535,sy&65535,sa*1024//360,len(mv),CX,CX*CY))
  save('texs.bin',lo(start).ljust(40,b'\0')+hi(start).ljust(40,b'\0')+bytes(mask).ljust(40,b'\0')+bytes(TP[n] for n in ids).ljust(40,b'\0'))
  # ---- panel (32 x 4 squares)
  def paste(im,name,x,y):
    for j,r in enumerate(W.patch(name)[0]):
      for i,c in enumerate(r):
        if c is not None and 0<=x+i<im.width and 0<=y+j<im.height: im.putpixel((x+i,y+j),P[c])
  def quant(im,x0,y0,h,pals):
    best=None
    for n,pal in enumerate(pals):
      e=0;o=[]
      for y in range(h):
        for x in range(8):
          c=im.getpixel((x0+x,y0+y))
          if len(c)==4 and c[3]<128: o.append(0);continue
          m=min((sum(q*(a-b)**2 for q,a,b in zip((.3,.5,.25),c,RGB[z])),i) for i,z in enumerate(pal) if len(c)==3 or i);e+=m[0];o.append(m[1])
      if best is None or e<best[0]: best=(e,n,o)
    _,n,o=best;t=b''
    for r in range(0,h,8):
      for b in(0,1): t+=bytes(sum((o[(r+y)*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8))
    return n,t
  from PIL import ImageEnhance
  bar=Image.new('RGB',(320,32));paste(bar,'STBAR',0,0);paste(bar,'STARMS',104,0);small=bar.crop((253,0,300,32))
  paste(bar,'STFST01',148,1);clean=bar.copy();clean.paste(bar.crop((280,0,290,32)).resize((48,32)),(252,0))   # the small words are put back at their own size
  LABEL=[(7,39,10),(54,97,44),(109,139,87),(187,226,144)];plain=bar.copy()                                    # AMMO, HEALTH, ARMS, ARMOR: from, to, new place
  for a,b,_ in LABEL: clean.paste(bar.crop((a,12,b,20)),(a,23))
  tone=lambda i:ImageEnhance.Contrast(ImageEnhance.Brightness(i).enhance(1.25)).enhance(1.25)
  bar=Image.new('RGB',(256,32));bar.paste(tone(clean.resize((240,32),Image.LANCZOS)),(8,0))                  # the 8 points on each side are not seen on a TV
  def glyph(name,w):                                       # a red number 14 x 16 -> ink and red, w wide
    d=W.patch(name)[0];g=Image.new('RGBA',(14,16));o=14-len(d[0])
    for y,r in enumerate(d):
      for x,c in enumerate(r):
        if c is not None: g.putpixel((x+o,y),P[c]+(255,))
    g=g.resize((w,16),Image.LANCZOS);return[[(q[3]>110,q[3]>110 and q[0]>85) for q in(g.getpixel((x,y)) for x in range(w))] for y in range(16)]
  def tiny(d,yellow='STYSNUM'):                            # a small number: 3 points of each line
    t=W.patch(yellow+str(d))[0];return[[c is not None and sum(P[c])>250 for c in(r+[None]*3)[:3]] for r in t[:6]]
  chars=bytearray();E=bytearray([5])*960;nt=bytearray(960)
  def skin(x0,y0):                                         # a square of the face: dots of the first palette
    q=[int(i) for i in np.argsort(lab(lin([RGB[n] for n in PAL[0]]))[:,0])];T=np.array([bar.getpixel((x0+x,y0+y)) for y in range(8) for x in range(8)],float)
    c=np.cumsum(match(PAL[0],lin(T),np.zeros(64,bool))[1][:,q],1);o=[q[(DOTS[i//8&3][i&3]>=c[i]).sum()] for i in range(64)]
    return 0,b''.join(bytes(sum((o[y*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8)) for b in(0,1))
  def square(x0,y0):                                       # the red numbers: only the red of the last palette, never its orange
    if x0//8 in(15,16): return skin(x0,y0)
    q=[bar.getpixel((x0+x,y0+y)) for y in range(8) for x in range(8)]
    if sum(r>80 and g<r*.45 for r,g,b in q)>0:
      o=[(2 if r>110 else 0) if g<r*.6 else int(r+g+b>130) for r,g,b in q]   # dark red: black, so the holes of the digits stay open
      return 3,b''.join(bytes(sum((o[y*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8)) for b in(0,1))
    return quant(bar,x0,y0,8,PAL)
  dots=[[None]*256 for y in range(32)]                    # what goes over the bar in the last palette: 0 black, 1 grey, 2 red, 3 yellow
  def put(rows,x,y,f):
    for j,r in enumerate(rows):
      for i,q in enumerate(r):
        if f(q) is not None: dots[y+j][x+i]=f(q)
  for x in(72,174): put(glyph('STTPRCNT',10),x,3,lambda q:2 if q[1] else 0 if q[0] else None)
  AX=(92,100,108);AY=(4,14)                               # each in the right half of its square, where the program can write it
  for i in range(6): put(tiny(i+2),AX[i%3],AY[i//3],lambda q:(3 if i==0 else 0) if q else None)
  for k,m in enumerate((200,50,50,300)):
    for i,c in enumerate('%3d'%m):
      if c!=' ': put(tiny(c),232+4*i,5+6*k,lambda q:3 if q else None)
    for i,(x,y) in enumerate(((230,0),(230,1),(229,2),(229,3),(228,4))): dots[5+6*k+y][x]=3
  words=[[sum(small.getpixel((x,y)))>390 for x in range(19)] for y in range(32)]
  for y in range(4,30): put([words[y]],196,y,lambda q:3 if q else None)
  # ---- the squares that change: a page of 16 for ammunition, health, armour (4 x 3, by columns), and one for the small numbers (2 x 4) and the weapons 3 to 7
  FIELD=[(c+x,y,p*16+x*3+y) for p,c in enumerate((1,5,18)) for x in range(4) for y in range(3)]+[(27+x,y,48+x*4+y) for x in(0,1) for y in range(4)]+[(12,0,56),(12,1,57),(12,2,58),(13,0,59),(13,1,60),(13,2,61),(11,1,62),(11,2,63)]
  def last(x0,y0):                                         # a square in the last palette
    o=[]
    for y in range(y0,y0+8):
      for x in range(x0,x0+8): o.append(dots[y][x] if dots[y][x] is not None else int(sum(bar.getpixel((x,y)))>130))
    return 3,b''.join(bytes(sum((o[y*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8)) for b in(0,1))
  names_={}                                                # the words under the numbers, at their own size: white, with their shadow
  for a,b,to in LABEL:
    for y in range(23,31):
      for x in range(a,b):
        q=sum(plain.getpixel((x,y)))
        if q>330 or q<110: names_[to+x-a,y+1]=3 if q>330 else 0
  def word(x0,y0):
    o=[names_.get((x,y),2 if sum(bar.getpixel((x,y)))>400 else int(sum(bar.getpixel((x,y)))>130)) for y in range(y0,y0+8) for x in range(x0,x0+8)]
    return 1,b''.join(bytes(sum((o[y*8+x]>>b&1)<<7-x for x in range(8)) for y in range(8)) for b in(0,1))
  FT={(x,y):n for x,y,n in FIELD};pages=bytearray(1024)
  for i in range(128):
    x,y=i%32,i//32;at=19*32+i
    if (x,y) in FT or any(dots[y*8+k//8][x*8+k%8] is not None for k in range(64)): n,t=last(x*8,y*8)
    elif y==3 and x not in(15,16) and any((x*8+k%8,y*8+k//8) in names_ for k in range(64)): n,t=word(x*8,y*8)
    else: n,t=square(x*8,y*8)
    chars+=t;E[at]=4|n<<6;nt[at]=i
    if (x,y) in FT: k=FT[x,y];pages[k*16:k*16+16]=t;nt[at]=128+k
  chars+=pages
  bits=lambda r:sum(v<<9-i for i,v in enumerate(r));G=[glyph('STTNUM%d'%d,10) for d in range(10)];pan=bytearray()
  for z in(0,1):
    for s in(0,8): pan+=bytes(bits([q[z] for q in r])>>s&255 for g in G for r in g)                            # ink low, ink high, red low, red high
  pan+=bytes(sum(v<<7-i for i,v in enumerate(r)) for d in range(10) for r in tiny(d)+[[0]*3]*(8-len(tiny(d))))
  save('panel.bin',pan)
  save('gfx.bin',bytes(chars),4096);save('exram.bin',E)
  for tx in range(26):
    for ty in range(16): nt[(ty+2)*32+tx+3]=(tx*16+ty)&255
  save('nt.bin',nt);save('pal.bin',[c for p in PAL+SP for c in p]);print('pictures',len(tex)//1024,'K')
