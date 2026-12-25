# A way on foot from the start to the exit of E1M1, with the rules of the player (width 32, height 56, steps of 24). usage: route.py <out.json>
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys,json,collections;sys.path.insert(0,'tools')
from wad import Wad,mine
class Z:                                                   # the map of the level
  M=Wad(mine()).map('E1M1');V=M['verts'];S=M['sectors'];SD=M['sides']
def secat(x,y):                                            # sector at a place: the side of the nearest line to the right
  b=None
  for l in Z.M['lines']:
    (x1,y1),(x2,y2)=Z.V[l[0]],Z.V[l[1]]
    if (y1>y)!=(y2>y):
      X=x1+(y-y1)*(x2-x1)/(y2-y1)
      if X>x and(b is None or X<b[0]): b=(X,l[6] if y2>y1 else l[5])
  return Z.SD[b[1]][5]
S=[list(s[:2]) for s in Z.S];S[4][1]=68
for d in(68,81,76): S[d][1]=44
LN=[(*Z.V[l[0]],*Z.V[l[1]],l) for l in Z.M['lines']];G=16;R=16
def cross(x,y,a):
  x1,y1,x2,y2=a[:4];x0,X,y0,Y=x-R,x+R,y-R,y+R
  if max(x1,x2)<=x0 or min(x1,x2)>=X or max(y1,y2)<=y0 or min(y1,y2)>=Y: return False
  e=[(y2-y1)*(p-x1)-(x2-x1)*(q-y1) for p in(x0,X) for q in(y0,Y)];return min(e)<0<max(e)
B=collections.defaultdict(list)
for a in LN:
  for i in range((min(a[0],a[2])-32)//64,(max(a[0],a[2])+32)//64+1):
    for j in range((min(a[1],a[3])-32)//64,(max(a[1],a[3])+32)//64+1): B[i,j].append(a)
def at(x,y):
  try: f,c=S[secat(x+.3,y+.3)]
  except (IndexError,TypeError): return None
  for a in B[x//64,y//64]:
    if cross(x,y,a):
      l=a[4]
      if l[6]==65535 or l[2]&1: return None
      for k in l[5:7]: q=S[Z.SD[k][5]];f=max(f,q[0]);c=min(c,q[1])
  return(f,c) if c-f>=56 else None
st=(1056,-3616);memo={};prev={st:None};q=collections.deque([st]);goal=None;ex=LN[330];gx,gy=(ex[0]+ex[2])/2,(ex[1]+ex[3])/2
while q:
  p=q.popleft();a=memo.get(p) or memo.setdefault(p,at(*p))
  if abs(p[0]-gx)<48 and abs(p[1]-gy)<48: goal=p;break
  for dx,dy in((G,0),(-G,0),(0,G),(0,-G)):
    n=(p[0]+dx,p[1]+dy)
    if n in prev: continue
    b=memo.get(n,0)
    if b==0: b=memo[n]=at(*n)
    if b and b[0]-a[0]<=24 and b[1]-a[0]>=56 and a[1]-b[0]>=56: prev[n]=p;q.append(n)
print('places reached',len(prev),'exit',goal);w=[]
while goal: w.append(goal);goal=prev[goal]
w=w[::-1];ok=lambda p,r:all((lambda x,y:at(x,y) is not None)(round(p[0]+(r[0]-p[0])*k/n),round(p[1]+(r[1]-p[1])*k/n)) for n in[max(1,int(max(abs(p[0]-r[0]),abs(p[1]-r[1]))//8))] for k in range(n+1))
o=[w[0]];i=0
while i<len(w)-1:
  j=min(len(w)-1,i+24)
  while j>i+1 and not ok(w[i],w[j]): j-=1
  i=j;o.append(w[i])
json.dump([(x,y,memo[x,y][0]) for x,y in o],open(sys.argv[1],'w'));print(len(o),'legs');print(o)
