# Reads the player's own copy of DOOM (data/DOOM.WAD, or DOOM1.WAD): lumps and maps. No data of the game is in this repository.
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import struct,os
def mine(): return next((p for p in('data/DOOM.WAD','data/DOOM1.WAD') if os.path.exists(p)),'data/DOOM.WAD')   # the whole game; the first episode alone has no plasma and no BFG
class Wad:
  def __init__(s,path):
    s.b=open(path,'rb').read();k,n,o=struct.unpack_from('<4sii',s.b);assert k in(b'IWAD',b'PWAD'),'not a WAD'
    s.dir=[(nm.rstrip(b'\0').decode('latin1'),p,l) for p,l,nm in(struct.unpack_from('<ii8s',s.b,o+16*i) for i in range(n))]
  def has(s,name): return any(d[0]==name for d in s.dir)
  def lump(s,name,after=0):
    i=next(i for i in range(after,len(s.dir)) if s.dir[i][0]==name);_,p,l=s.dir[i];return s.b[p:p+l]
  def map(s,name):
    i=next(i for i,d in enumerate(s.dir) if d[0]==name);st=lambda q:q.split(b'\0')[0].decode('latin1')
    rec=lambda n,f:[struct.unpack_from(f,l,k) for l in[s.lump(n,i)] for k in range(0,len(l),struct.calcsize(f))]
    return dict(things=rec('THINGS','<5h'),                      # x, y, angle, type, flags
      lines=rec('LINEDEFS','<7H'),                               # v1, v2, flags, special, tag, right side, left side
      sides=[(x,y,st(a),st(b),st(c),n) for x,y,a,b,c,n in rec('SIDEDEFS','<hh8s8s8sH')],
      verts=rec('VERTEXES','<hh'),
      sectors=[(f,c,st(a),st(b),l,sp,t) for f,c,a,b,l,sp,t in rec('SECTORS','<hh8s8s3h')])   # floor, ceiling, flats, light, special, tag
  # ---- pictures: rows of colours 0-255, None = transparent
  def palette(s): p=s.lump('PLAYPAL')[:768];return [tuple(p[i:i+3]) for i in range(0,768,3)]
  def patch(s,name):                                       # -> picture, x and y of its origin
    b=s.lump(name);w,h,ox,oy=struct.unpack_from('<4h',b);o=[[None]*w for _ in range(h)]
    for x in range(w):
      p=struct.unpack_from('<i',b,8+4*x)[0]
      while b[p]!=255:
        for j in range(b[p+1]): o[b[p]+j][x]=b[p+3+j]
        p+=b[p+1]+4
    return o,ox,oy
  def flat(s,name): b=s.lump(name);return [list(b[i*64:i*64+64]) for i in range(64)]
  def texture(s,name):
    b=s.lump('PNAMES');names=[b[4+8*i:12+8*i].split(b'\0')[0].decode().upper() for i in range(struct.unpack_from('<i',b)[0])];b=s.lump('TEXTURE1')
    for i in range(struct.unpack_from('<i',b)[0]):
      p=struct.unpack_from('<i',b,4+4*i)[0]
      if b[p:p+8].split(b'\0')[0].decode()==name:
        w,h=struct.unpack_from('<hh',b,p+12);o=[[0]*w for _ in range(h)]
        for k in range(struct.unpack_from('<h',b,p+20)[0]):
          x,y,n=struct.unpack_from('<hhh',b,p+22+10*k);q,_,_=s.patch(names[n])
          for j,r in enumerate(q):
            for i2,c in enumerate(r):
              if c is not None and 0<=x+i2<w and 0<=y+j<h: o[y+j][x+i2]=c
        return o
    raise KeyError(name)
