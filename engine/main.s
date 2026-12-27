; DooN - the program: screen, columns, player, doors. The view itself is in view.s.
; The picture is 104 columns of 128 pixels, two wide, drawn into tiles in writable memory (MMC5 with 32K of CHR-RAM).
; $6000 RAM: bank 1 = tiles on their way to the screen (from $8000 then) and tables; bank 0 = the code that draws, one piece for each line;
; 2 and 3 (from $8000) = strips of the columns
; $8000 pictures, strips, squares of the map; $A000 view and its tables, or the table of colours; $C000 map, or colours, or planes; $E000 this file
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
.include "sizes.inc"
.ifndef WAIT
WAIT=138           ; the screen comes on between the visible part of line 13 and line 14
.endif
EYE=41
DEADEYE=6
TALL=56
notes=$8000+52*9*17 ; palettes of the image being drawn, after the strips
MAXS=17            ; strips in a column, 9 bytes each
FAT=16
CACHE=64          ; corners remembered
LINB=$80|120
BLKB=$80|121
GEOB=$80|122
PLNRB=$80|92
FLATB=$80|93         ; a bank for each picture
PLNFB=$80|104        ; pixels one wide: planes, tables of colours for the left and the right halves, tables of the floors
LUTFB=$80|105
FOURB=$80|109
GFXB=$80|115
DRAWB=$80|112
BLASTB=$80|113
MINDB=$80|116       ; what the monsters do
GUNB=$80|110         ; the weapons: code and places of the sprites, tiles
GCHRB=$80|111
GUNBB=$80|117        ; tiles of the other weapons, and where their sprites go
GUNCB=$80|89
COLB=$80|114
.include "thing.inc"
.include "things.inc"
.macro MOV16 va,vb
 lda va
 sta vb
 lda va+1
 sta vb+1
.endmacro
.macro ADD16 va,vb
 lda va
 clc
 adc vb
 sta va
 lda va+1
 adc vb+1
 sta va+1
.endmacro
.macro SUB16 va,vb,vc       ; c = a - b
 lda va
 sec
 sbc vb
 sta vc
 lda va+1
 sbc vb+1
 sta vc+1
.endmacro
.macro LESS va,vb          ; minus when a < b, with sign
 lda va
 cmp vb
 lda va+1
 sbc vb+1
 bvc *+4
 eor #$80
 asl
.endmacro                ; -> carry set when a < b
.segment "HDR"
 .byte "NES",$1a,64,0,$50,8,0,0,10,9,0,0,0,0        ; NES 2.0: 1M of program, 32K of writable memory for tiles, 64K of RAM
.zeropage            ; always the same
flag: .res 1     ; 0 idle, 1 going to the screen, 2 waiting for its colours
half: .res 1     ; which of the two images is being sent
part: .res 1     ; next page to send, 0-25
b8: .res 1       ; bank at $8000
frames: .res 1
done: .res 1
took: .res 1
last: .res 1
irqn: .res 1
second: .res 1
angl: .res 1
angh: .res 1
.segment "ZPD":zeropage ; while the image is drawn, in the place of what the view uses
tx: .res 2
fr: .res 1
stl: .res 1
sth: .res 1
sy: .res 1
lph: .res 1
lp0: .res 8      ; lines 0-3 of the table of colours
ltn: .res 2      ; light of a floor, then of its dark part
pg: .res 16      ; palettes of the squares of this column of tiles: page of the table, bits 6-7
pq: .res 16
qf: .res 16      ; squares of one colour, and whether they are
qg: .res 16
rps: .res 8      ; strips of the four columns, and how many are left
cn: .res 4
rp: .res 2
ph: .res 1
s0_: .res 1
s9_: .res 1
qs: .res 1
qe: .res 1
cy_: .res 1
lgt: .res 2
idx: .res 2
gop: .res 2
epp: .res 2
eps: .res 1
col: .res 1
col2: .res 1
sb_: .res 1
cq: .res 1
vp=fr           ; for the vote, before anything is drawn
vc=stl
ve=sth
vk=sy
vn=lph
voff=ltn
.segment "ZPB":zeropage
votes=colbuf        ; before the drawing it is all zero, and vote leaves it so
full=colbuf+64
colbuf: .res 128 ; the four columns being drawn, a byte for each line
.segment "ZPV":zeropage ; while the view is made
src: .res 2
c1: .res 1
ia: .res 1         ; places of the two corners of a wall
ib: .res 1
yk: .res 1         ; next free byte in the strips of this column
plo: .res 3        ; pictures of a wall: above, below, whole. First column, mask, palette, first row less the eye
pmk: .res 3
ppl: .res 3
pro: .res 3
rb: .res 2
bxp: .res 16       ; tables of the boxes for the two sides of the view, of nodes and of zones
bxc: .res 8        ; the player, as those tables count
mda: .res 1
mdb: .res 1
sp_: .res 2
p1_: .res 2
t0_: .res 1
t1_: .res 1
t2_: .res 1
t3_: .res 1
t4_: .res 1
t5_: .res 1
t6_: .res 1
t7_: .res 1
ma: .res 2
mb: .res 2
mr: .res 5
mq: .res 4
m3: .res 3
uu: .res 2
zz: .res 2
ss: .res 3
ds: .res 3
vv: .res 3
dv: .res 3
ly: .res 12
ld: .res 12
tz: .res 2
tu: .res 2
ps: .res 3
rn: .res 2
fx: .res 1
q1: .res 2
q2: .res 2
q3: .res 2
q4: .res 2
el: .res 2
er: .res 2
h0: .res 2
h1: .res 2
h2: .res 2
h3: .res 2
eye: .res 2
et: .res 1
eb: .res 1
e0: .res 1
e1: .res 1
cx: .res 1
x1: .res 1
x2: .res 1
slot: .res 1
nopen: .res 1
gotx: .res 1
ek: .res 1
tcol: .res 1
tcb: .res 1
ts: .res 2
tlight: .res 1
ltp: .res 2
segp: .res 2
nseg: .res 1
stk: .res 1
nd: .res 1
sg: .res 8
sd: .res 9
ua: .res 2
za: .res 2
ub: .res 2
zb: .res 2
ca: .res 2
cb: .res 2
sa: .res 3
sb: .res 3
s1: .res 3
s2: .res 3
fa: .res 1
fb: .res 1
wa: .res 2
wb: .res 2
flcol: .res 1
clcol: .res 1
markc: .res 1
markf: .res 1
solid: .res 1
isup: .res 1
islo: .res 1
sinm: .res 1
sins: .res 1
cosm: .res 1
coss: .res 1
pxq: .res 2
pyq: .res 2
qx: .res 2
qy: .res 2
k1: .res 2
k2: .res 2
ldx_: .res 2
ldy_: .res 2
fh: .res 1
.segment "LOW"          ; the console's own memory, after the sprites
phi: .res 3
sga: .res 1
sgb: .res 1
rk: .res 1
fs: .res 1
ns: .res 104
topc: .res 104
botc: .res 104
pv: .res 64
stid: .res 40
stlf: .res 40
lost: .res 1
pxf: .res 1
pxl: .res 1
pxh: .res 1
pyf: .res 1
pyl: .res 1
pyh: .res 1
sub: .res 1
sec_: .res 1
floorz: .res 2
npos: .res 6
; the player
pside: .res 1      ; which half of the counters the screen part is filling
held: .res 16      ; frames each button was down
hits: .res 2       ; buttons pressed
oldpad: .res 1
vblank: .res 1     ; the interrupt of the end of the screen counts here: reading $2002 in a loop misses it now and then
extra: .res 1      ; more pages for each frame: 0 on a console, set by an emulator that runs faster and stands still for them
exn: .res 1
fine: .res 1       ; pixels one wide: 1 the left halves of the columns, 2 the right ones
bias: .res 2       ; how much the columns move for that, in 256ths
eyes: .res 2        ; height of the eyes, kept for the second half of a fine image
b3: .res 1         ; the bank at $6000, for the interrupt to put back
mov: .res 1        ; not 0: the player has moved since the last image
fcol: .res 1       ; the column that the code of the floors is ready for
fbu: .res 2        ; the place of the player in the picture, for each sign of the direction
fbv: .res 4
lutb: .res 1
was: .res 6        ; where the player was in the last image
pad: .res 1
ticks: .res 1
hh: .res 8
hit: .res 1
dxv: .res 3
dyv: .res 3
steps: .res 1
bx0: .res 2
bx1: .res 2
by0: .res 2
by1: .res 2
ln: .res 12
tfl: .res 2
tce: .res 2
block: .res 1
using: .res 1
lp_: .res 2
mst: .res 8        ; what moves: 0 still, 1 going, 2 waiting, 3 coming back, 4 for good
mwt: .res 8
mv_: .res 1
cnt: .res 1
vul: .res CACHE+1
vuh: .res CACHE+1
vzl: .res CACHE+1
vzh: .res CACHE+1
vcl: .res CACHE+1
fu: .res 2         ; floors: how much of the picture goes by for each unit of distance, in this column. 8.7 with sign, along x and against y
fv: .res 2
su: .res 2         ; the same from a column to the next
sv: .res 2
fum: .res 4        ; for the four columns: size and sign
fus: .res 4
fvm: .res 4
fvs: .res 4
fkey: .res 4       ; the last four heights, the first line near enough for each, and its distances
fmin: .res 4
fnext: .res 1
fdist: .res 256
.segment "STK"        ; under the stack, which stays far above
mz: .res NW+NB     ; the zone of each thing that moves
cellh: .res 1      ; cells over 255
gld: .res 1        ; pages of the weapon still to send, their bank and first page, and whose they are
gldb: .res 1
glds: .res 1
gset: .res 1
glowc: .res 1      ; plasma or BFG in sight, for their bright colour in the third palette: on the screen, last sent, of the image being made, of the one complete
glowl: .res 1
glown: .res 1
glowp: .res 1
gpal: .res 15       ; colours of the sprites
.segment "BUFFER"
tiles: .res 256*26
.segment "BSS"
vch: .res CACHE+1
vs0: .res CACHE+1
vs1: .res CACHE+1
vs2: .res CACHE+1
vfl: .res CACHE+1
vkey: .res CACHE
vcx: .res CACHE+1
secfl: .res 88
secfh: .res 88
seccl: .res 88
secch: .res 88
newex: .res 416
pick: .res 1       ; what a dead one left, under the player
.segment "FLATS"
 .incbin "flats.bin"
.segment "LUTF"
 .incbin "lutf.bin"
.segment "FOURS"
 .incbin "fours.bin"
.segment "PLANF"
.include "fine.s"
.segment "PLANR"
.include "finer.s"
.segment "TEX"
 .incbin "tex.bin"
.segment "THINGS"
 .incbin "things.bin"
.segment "THTAB"
 .incbin "thingtab.bin"
.segment "THCODE"
.include "things.s"
.segment "GFX"
 .incbin "gfx.bin"
secdat: .incbin "sectors.bin"
.segment "PVS"
 .incbin "pvs.bin"
.segment "LINES"
 .incbin "lines.bin"
.segment "BLOCKS"
blk: .incbin "blocks.bin"
.segment "SEGS"
 .incbin "segs.bin"
.segment "SIDES"
 .incbin "sides.bin"
.segment "NODES"
 .incbin "nodes.bin"
.segment "DRAW"      ; 8K of RAM: no loops, a piece of code for every line, stopped by an rts put where the strip ends
.macro CELL i,lt       ; a new square: its palette
 lda pg+i/8
 ora lt
 sta lp0+1
 sta lp0+3
 sta lp0+5
 sta lp0+7
.endmacro
.repeat 128,I        ; one colour: Y
.ident(.sprintf("f%d",I)):
.if I>0 .and (I&7)=0
.if I>=24 .and I<80
 CELL I,ltn+1
.else
 CELL I,ltn
.endif
.endif
 lda (lp0+(I&3)*2),y
 ora colbuf+I
 sta colbuf+I
.endrepeat
f128: rts
.repeat 128,I        ; pictures, small: X = Y = row
.ident(.sprintf("t%d",I)):
.if I>0 .and (I&7)=0
 CELL I,lph
.endif
 lda (tx),y
 tay
 lda (lp0+(I&3)*2),y
 ora colbuf+I
 sta colbuf+I
 lda fr
 adc stl
 sta fr
 txa
 adc sth
 tax
 tay
.endrepeat
t128: rts
.repeat 128,I        ; pictures, large, where a row covers a line or more: X = row, Y = its colour
.ident(.sprintf("mm%d",I)):
.if I>0 .and (I&7)=0
 CELL I,lph
.endif
 lda (lp0+(I&3)*2),y
 ora colbuf+I
 sta colbuf+I
 lda fr
 adc stl
 sta fr
 bcc :+
 inx
 txa
 tay
 lda (tx),y
 tay
 clc
:
.endrepeat
mm128: rts
.include "floor.s"
.segment "FAST"      ; runs in RAM: addresses change as it goes
fast:
send:              ; a page of tiles from $8000 + 256 * A
.repeat 32,I
 sta .ident(.sprintf("sd%d",I))+2
.endrepeat
 ldx #0
sendl:
.repeat 32,I
.ident(.sprintf("sd%d",I)): lda $8000+I,x
 sta $2007
.endrepeat
 txa
 clc
 adc #32
 tax
 bne sendj
 rts
sendj: jmp sendl
fastend:
.segment "GUNS"
.include "guns.s"
.include "fx.inc"
.segment "GUNCHR"
 .incbin "gunchr.bin"
.segment "GUNCH1"
 .incbin "gunb.bin"
.segment "GUNCH2"
 .incbin "gunc.bin"
.segment "AUDIO"     ; the rest of the bank of INIT, seen at $8000
.include "sound.s"
SNDB=$80|126
.segment "INIT"
nt: .incbin "nt.bin"
ex: .incbin "exram.bin"
pals: .incbin "pal.bin"
.code
.import __FAST_LOAD__
fpt: .incbin "fpt.bin"
tsl: .incbin "texs.bin"
tsh=tsl+40
tmask=tsl+80
tpal=tsl+120
SFC=secinfo
SCC=secinfo+128
SLI=secinfo+256
secinfo: .incbin "sectors.bin",512,384
mvs: .incbin "movers.bin"
mceil=mvs+8
mhl=mvs+16
mhh=mvs+24
mtl=mvs+32
mth=mvs+40
mspd=mvs+48
mwait=mvs+56
mcxl=mvs+64
mcxh=mvs+72
mcyl=mvs+80
mcyh=mvs+88
sflat: .incbin "sflat.bin"
frow: .incbin "frow.bin"
ltl: .lobytes t0,t1,t2,t3,t4,t5,t6,t7
lth: .hibytes t0,t1,t2,t3,t4,t5,t6,t7
lfl: .lobytes f0,f1,f2,f3,f4,f5,f6,f7
lfh: .hibytes f0,f1,f2,f3,f4,f5,f6,f7
reset:
 sei
 cld
 ldx #$ff
 txs
 inx
 stx $2000
 stx $2001
 stx $5010
 stx $4010
 inx
 stx $5113
 dex
 lda #$40
 sta $4017
 lda #3
 sta $5100
 lda #1
 sta $5101         ; tiles in banks of 4K
 sta $5104         ; a bank and a palette for every square
 sta $5103
 lda #2
 sta $5102
 lda #$44
 sta $5105
 lda #0
 sta $5130
 sta $5200
 lda #GEOB
 sta $5115
 lda #$80|126
 sta $5116
 jmp prepare
.segment "INIT"
prepare:
: bit $2002
 bpl :-
: bit $2002
 bpl :-
 ldx #0
 txa
: sta 0,x
 sta $200,x
 sta $300,x
 sta $400,x
 sta $500,x
 sta $600,x
 cpx #$f0
 bcs *+5
 sta $700,x
 inx
 bne :-
 lda #$20
 sta $2000         ; sprites of 8 x 16 from the start: with those of 8 x 8 the MMC5 would send the tiles through the banks of the sprites
 ; tiles of the panel in bank 4, of the weapons in banks 6 and 7; 5 stays empty
 lda #GCHRB
 sta $5114
 lda #6
 ldx #$80
 jsr load4k
 lda #7
 ldx #$90
 jsr load4k
 lda #GFXB         ; stays for heights
 sta $5114
 lda #4
 ldx #$80
 jsr load4k
 jsr heights
 jsr wipe
 lda #$20
 jsr names
 lda #$24
 jsr names
 lda #$3f
 sta $2006
 lda #0
 sta $2006
 tax
: lda pals,x
 sta $2007
 inx
 cpx #32
 bne :-
 ldx #0
 stx cellh
 stx gld
 stx gset
 stx glown
 stx glowp
 stx glowl
 stx glowc
 lda #$F8         ; no sprites yet
: sta $200,x
 inx
 bne :-
 ; the fast part to RAM
 .assert fastend-fast<=$200,error
: lda __FAST_LOAD__,x
 sta fast,x
 lda __FAST_LOAD__+$100,x
 sta fast+$100,x
 inx
 bne :-
 stx $5113         ; the drawing code to bank 0
 lda #DRAWB
 sta $5114
 stx src
 stx mb
 lda #$80
 sta src+1
 lda #$60
 sta mb+1
 ldy #0
: lda (src),y
 sta (mb),y
 iny
 bne :-
 inc src+1
 inc mb+1
 bpl :-
 lda #1
 sta $5113
 lda #0
 sta $2003
 lda #2
 sta $4014
 lda #6
 sta $5123         ; sprites
 lda #7
 sta $5127
 jsr sync
 lda #$18
 sta $2001         ; from here the cartridge counts lines
 ; the colours of all squares: only while the screen is being drawn
 jsr delay
 ldx #0
: lda ex,x
 sta $5c00,x
 lda ex+$100,x
 sta $5d00,x
 lda ex+$200,x
 sta $5e00,x
 inx
 bne :-
: lda ex+$300,x
 sta $5f00,x
 inx
 cpx #$c0
 bne :-
 jsr sync
 lda #SNDB
 sta $5114
 jsr soundon
 lda #1
 sta b3
 lda b8
 sta $5114
 lda #$ff
 sta want
 jsr top
 cli
 jmp start
.code
start: lda #GEOB
 sta $5115
 jsr newgame
 lda #MINDB
 sta $5115
 jsr minit
 lda #GEOB
 sta $5115
 lda #<STARTX4
 sta pxl
 lda #>STARTX4
 sta pxh
 lda #<STARTY4
 sta pyl
 lda #>STARTY4
 sta pyh
 lda #<STARTA
 sta angl
 lda #>STARTA
 sta angh
 lda #128
 sta pxf
 sta pyf
again:
 jsr events
 jsr player
 jsr minds
 ldy #0
 lda pxl
 cmp was+0
 beq :+
 iny
 sta was+0
: lda pxh
 cmp was+1
 beq :+
 iny
 sta was+1
: lda pyl
 cmp was+2
 beq :+
 iny
 sta was+2
: lda pyh
 cmp was+3
 beq :+
 iny
 sta was+3
: lda angl
 cmp was+4
 beq :+
 iny
 sta was+4
: lda angh
 cmp was+5
 beq :+
 iny
 sta was+5
: sty mov
 lda #1
 sta fine
 lda eye
 sta eyes
 lda eye+1
 sta eyes+1
 lda #64
 sta bias
 lda #0
 sta bias+1
 lda #LUTFB
 jsr make
 inc fine
 lda eyes
 sta eye
 lda eyes+1
 sta eye+1
 lda #<-64
 sta bias
 lda #>-64
 sta bias+1
 lda #LUTFB+2
 jsr make
 lda #PLNFB
 sta $5116
 jsr finish
 lda glown
 sta glowp
 lda #0
 sta part
 lda #1
 sta flag
 lda frames
 sec
 sbc last
 sta took
 lda frames
 sta last
 inc done
 jmp again
make: sta lutb
 lda #GEOB
 sta $5115
 jsr view
 lda fine
 lsr
 bcs :+
 lda #THRAM        ; what a shot would meet
 sta b8
 sta $5114
 lda #COLB
 sta $5116
 lda #GUNRAM
 sta b3
 sta $5113
 jsr aim
 lda #1
 sta b3
 sta $5113
: jmp image
heights:
 ldx #87
: lda secdat,x
 sta secfl,x
 lda secdat+128,x
 sta secfh,x
 lda secdat+256,x
 sta seccl,x
 lda secdat+384,x
 sta secch,x
 dex
 bpl :-
 rts
delay: ldx #4            ; some 45 lines: the colours of the squares must reach the MMC5 before the image ends
 ldy #0
: dey
 bne :-
 dex
 bne :-
 rts
sync: bit $2002
: bit $2002
 bpl :-
 lda #0
 sta $2005
 sta $2005
 lda #$A8
 sta $2000
 rts
load4k: sta $512b
 stx src+1
 ldy #0
 sty src
 sty $2006
 sty $2006
 ldx #16
: lda (src),y
 sta $2007
 iny
 bne :-
 inc src+1
 dex
 bne :-
 rts
wipe: ldx #5
 jsr @w
 ldx #0
 jsr @w
 ldx #1
 jsr @w
 ldx #2
 jsr @w
 ldx #3
@w: stx $512b
 lda #0
 sta $2006
 sta $2006
 ldx #16
 tay
: sta $2007
 iny
 bne :-
 dex
 bne :-
 rts
names: sta $2006
 lda #0
 sta $2006
 tay
 lda #<nt
 sta src
 lda #>nt
 sta src+1
 ldx #4
: lda (src),y
 sta $2007
 iny
 bne :-
 inc src+1
 dex
 bne :-
 rts
; ---- the image: every strip of every column, four columns at a time
image: lda #PLNFB        ; before the drawing takes the place of sine and cosine
 sta $5116
 jsr dirs
 lda #0            ; floors, while the player moves: one line in two takes the point of the line above
 sta b3
 sta $5113
 lda #flh0a-flj0-2
 ldx #flh2a-flj2-2
 ldy mov
 bne :+
 lda #fl1-flj0-2
 ldx #fl3-flj2-2
: sta flj0+1
 stx flj2+1
 lda #1
 sta b3
 sta $5113
 ldx #0
 txa
: sta colbuf,x
 inx
 bpl :-
 ldx #15
: sta qg,x
 dex
 bpl :-
 sta tx
 sta col
 sta col2
 ldx #7
: lda lpinit,x
 sta lp0,x
 dex
 bpl :-
four4: lda #PLNFB
 sta $5116
 jsr dirs4
 lda fine
 cmp #2
 bne :+
 jsr again2        ; the palettes of the squares: the ones of the left halves
: ldy #0            ; the code that draws, and the colours
 sty b3
 sty $5113
 ldx lutb
 stx $5115
 inx
 stx $5116
 ldx col
 lda cbank,x
 sta sb_
 sta b8
 sta $5114
.repeat 4,C
 lda bsl+C,x
 sta rps+C*2
 lda bsh+C,x
 sta rps+C*2+1
 ldy ns+C,x
 lda strn,y
 sta cn+C
.endrepeat
 lda fine
 cmp #2
 beq :+
 jsr vote
: lda #THCB
 sta $5116
 jsr tdrawn
 ldx lutb
 stx $5115
 inx
 stx $5116
; pictures first, until each column has a floor or a ceiling next
more:
.macro ROWC1 C
.local loop,next,left
loop: lda cn+C
 bne :+
 jmp rest
: ldy #1
 lda (rps+C*2),y
 beq next
 lda #C*4
 sta ph
 lda rps+C*2
 sta rp
 clc
 adc #9
 sta rps+C*2
 lda rps+C*2+1
 sta rp+1
 adc #0
 sta rps+C*2+1
 dec cn+C
 jsr picstrip
 jmp loop
next:
.endmacro
.repeat 4,I
 ROWC1 I
.endrepeat
 ldy #3            ; the same colour in all four?
 lda (rps),y
 cmp (rps+2),y
 bne odd
 cmp (rps+4),y
 bne odd
 cmp (rps+6),y
 bne odd
 jmp same
odd: lda cn          ; no: the columns with more strips to go draw one alone
 ldx #3
: cmp cn,x
 bcs :+
 lda cn,x
: dex
 bne :--
 sta cq
.macro ROWC2 C
.local no
 lda cn+C
 cmp cq
 bne no
 ldx #C*2
 jsr alone
no:
.endmacro
.repeat 4,I
 ROWC2 I
.endrepeat
 jmp more
rest:
.macro ROWC3 C
.local loop,no
loop: lda cn+C
 beq no
 ldx #C*2
 jsr alone
 jmp loop
no:
.endmacro
.repeat 4,I
 ROWC3 I
.endrepeat
 lda #THCB
 sta $5116
 jsr toverd
 ; all drawn: into tiles, once the ones of the last image in this place have gone to the screen
@gone: lda flag
 cmp #1
 bne :+
 lda col2
 cmp part
 bcs @gone
: lda #1
 sta b3
 sta $5113
 ldx fine
 dex
 bne :+
 lda #PLNFB
 sta $5116
 jsr pleft
 jmp @built
: lda #PLNRB
 sta $5116
 jsr pright
@built: inc col2
 lda col
 clc
 adc #4
 sta col
 cmp #104
 bcs :+
 jmp four4
: rts
lpinit: .byte 0,0,64,0,128,0,192,0
same: tax
 ldy #8            ; a floor with its picture: one column at a time
 lda (rps),y
 ora (rps+2),y
 ora (rps+4),y
 ora (rps+6),y
 and #64
 beq :+
 jmp odd
:
 jsr shades
 ldy #8            ; the lines they share
 lda (rps),y
.repeat 3,C
 cmp (rps+C*2+2),y
 bcs *+4
 lda (rps+C*2+2),y
.endrepeat
 sta qs
 ldy #0
 lda (rps),y
.repeat 3,C
 cmp (rps+C*2+2),y
 bcc *+4
 lda (rps+C*2+2),y
.endrepeat
 sta qe
 cmp qs
 beq apart
 bcs :+
apart:
 lda #0            ; none
 sta qs
 sta qe
: ; what is left of each one, above and below
.macro ROWC4 C
.local both_,above,below
 ldy #0
 lda qe
 beq both_
 lda (rps+C*2),y
 cmp qe
 beq above
 sta s9_
 lda qe
 sta s0_
 lda #C*4
 sta ph
 jsr flatstrip
above: ldy #8
 lda (rps+C*2),y
 cmp qs
 beq below
 sta s0_
 lda qs
 sta s9_
 lda #C*4
 sta ph
 jsr flatstrip
 jmp below
both_: lda (rps+C*2),y
 sta s9_
 ldy #8
 lda (rps+C*2),y
 sta s0_
 lda #C*4
 sta ph
 jsr flatstrip
below: lda rps+C*2
 clc
 adc #9
 sta rps+C*2
 bcc :+
 inc rps+C*2+1
: dec cn+C
.endmacro
.repeat 4,I
 ROWC4 I
.endrepeat
 lda qe
 bne :+
 jmp more
: ; ---- the shared part, a byte for each line. Whole squares are only noted down
 lda cy_
 and #15
 sta idx+1
 lda lgt+1
 asl
 asl
 asl
 asl
 ora idx+1
 sta idx+1
 lda cy_
 and #15
 sta idx
 lda lgt
 asl
 asl
 asl
 asl
 ora idx
 sta idx
 lda qs
 and #7
 beq @whole
 lda qs
 ora #7
 clc
 adc #1
 cmp qe
 bcs @last
 pha
 jsr some
 pla
 sta qs
@whole: lda qe
 lsr
 lsr
 lsr
 sta cq
 lda qs
 lsr
 lsr
 lsr
 tax
 cpx cq
 beq @tail
: lda pq,x
 ldy dark,x
 ora idx,y
 sta qf,x
 inc qg,x
 inx
 cpx cq
 bne :-
 txa
 asl
 asl
 asl
 sta qs
@tail: lda qs
 cmp qe
 beq @o
@last: lda qe
 jsr some
@o: jmp more
some: sta s9_      ; lines qs to A, in one square
 lda qs
 lsr
 lsr
 lsr
 tax
 lda pq,x
 ldy dark,x
 ora idx,y
 sta gop           ; its four lines
 lda fine
 asl
 asl
 ora #$80
 sta epp
 lda #FOURB
 sta b8
 sta $5114
 ldx qs
 ldy #0
: txa
 and #3
 ora epp
 sta gop+1
 lda (gop),y
 sta colbuf,x
 inx
 cpx s9_
 bne :-
 lda sb_
 sta b8
 sta $5114
 rts
; colour with its light, X -> colour, light, light where it is dark
shades: txa
 and #63
 sta cy_
 txa
 asl
 rol
 rol
 and #3
 sta lgt
 beq :+
 sec
 sbc #1
: sta lgt+1
 rts
dark: .byte 0,0,0,1,1,1,1,1, 1,1,0,0,0,0,0,0
; the next strip of the column X/2, whatever it is
alone: lda rps,x
 sta rp
 clc
 adc #9
 sta rps,x
 lda rps+1,x
 sta rp+1
 adc #0
 sta rps+1,x
 txa
 asl
 sta ph
 lsr
 lsr
 tax
 dec cn,x
 ldy #1
 lda (rp),y
 bne picstrip
 tay
 lda (rp),y
 sta s9_
 ldy #8
 lda (rp),y
 sta s0_
 ldy #3
 lda (rp),y
 tax
 jsr shades
 lda s0_
 cmp #64
 bcc flatstrip
 jsr floorstrip
 bcc flatstrip
 rts
flatstrip: lda ph
 ora lgt
 sta ltn
 lda ph
 ora lgt+1
 sta ltn+1
 lda s0_
 lsr
 lsr
 lsr
 tay
 ldx dark,y
 lda pg,y
 ora ltn,x
 sta lp0+1
 sta lp0+3
 sta lp0+5
 sta lp0+7
 ldx s0_
 lda flo,x
 sta gop
 lda fhi,x
 sta gop+1
 ldx s9_
 lda flo,x
 sta epp
 lda fhi,x
 sta epp+1
 ldy #0
 lda (epp),y
 sta eps
 lda #$60
 sta (epp),y
 ldy cy_
 jsr go
 ldy #0
 lda eps
 sta (epp),y
 rts
go: jmp (gop)
picstrip: ldy #0
 lda (rp),y
 sta s9_
 ldy #8
 lda (rp),y
 sta s0_
 dey
 lda (rp),y
 sta sth
 dey
 lda (rp),y
 sta stl
 dey
 lda (rp),y
 sta sy
 dey
 lda (rp),y
 sta fr
 dey
 lda (rp),y
 asl
 rol
 rol
 and #3
 ora ph
 sta lph
 dey
 lda (rp),y
 sta tx+1
 dey
 lda (rp),y
 sta b8
 sta $5114
 lda s0_
 tax
 lsr
 lsr
 lsr
 tay
 lda pg,y
 ora lph
 sta lp0+1
 sta lp0+3
 sta lp0+5
 sta lp0+7
 lda sth
 beq large
 lda tlo,x
 sta gop
 lda thi,x
 sta gop+1
 ldx s9_
 lda tlo,x
 sta epp
 lda thi,x
 sta epp+1
 ldy #0
 lda (epp),y
 sta eps
 lda #$60
 sta (epp),y
 ldy sy
 ldx sy
 clc
 jmp both
large: lda mlo,x
 sta gop
 lda mhi,x
 sta gop+1
 ldx s9_
 lda mlo,x
 sta epp
 lda mhi,x
 sta epp+1
 ldy #0
 lda (epp),y
 sta eps
 lda #$60
 sta (epp),y
 ldx sy
 ldy sy
 lda (tx),y
 tay
 clc
both: jsr go
 ldy #0
 lda eps
 sta (epp),y
 lda sb_
 sta b8
 sta $5114
 rts
fheight: ; ---- distances of all lines for this height
 tay
 lda fnext
 tax
 clc
 adc #1
 and #3
 sta fnext
 tya
 sta fkey,x
 sta $5205
 txa
 asl
 asl
 asl
 asl
 asl
 asl
 clc
 adc #<fdist
 sta gop
 lda #>fdist
 adc #0
 sta gop+1
 stx cq
 ldy #63
@d: lda frow,y
 sta $5206
 lda $5206
 sta idx
 lda frow+64,y
 sta $5206
 lda $5206
 bne @far
 lda $5205
 clc
 adc idx
 bcs @far
 sta (gop),y
 dey
 bpl @d
@far: tya
 clc
 adc #65
 ldx cq
 sta fmin,x
 rts
fcell: txa
 lsr
 lsr
 lsr
 tay
 lda pg,y
 cpy #10
 bcs :+
 ora ltn+1
 bne :++
: ora ltn
: sta lp0+1
 sta lp0+3
 sta lp0+5
 sta lp0+7
 clc
 rts
fel: .lobytes fl0,fl1,fl2,fl3
feh: .hibytes fl0,fl1,fl2,fl3
flo: .repeat 129,I
 .byte <.ident(.sprintf("f%d",I))
.endrepeat
fhi: .repeat 129,I
 .byte >.ident(.sprintf("f%d",I))
.endrepeat
tlo: .repeat 129,I
 .byte <.ident(.sprintf("t%d",I))
.endrepeat
thi: .repeat 129,I
 .byte >.ident(.sprintf("t%d",I))
.endrepeat
mlo: .repeat 129,I
 .byte <.ident(.sprintf("mm%d",I))
.endrepeat
mhi: .repeat 129,I
 .byte >.ident(.sprintf("mm%d",I))
.endrepeat
strn: .repeat MAXS*9+1,I ; ns is in bytes
 .byte I/9
.endrepeat
bsl: .repeat 104,I
 .byte <($8000+(I .mod 52)*9*MAXS)
.endrepeat
bsh: .repeat 104,I
 .byte >($8000+(I .mod 52)*9*MAXS)
.endrepeat
cbank: .repeat 104,I
 .byte 2+I/52
.endrepeat
; every square gets the palette that most of its two middle columns ask for. A column that fills a square with one is only noted
vote: lda rps+2
 sta rp
 lda rps+3
 sta rp+1
 lda #0
 sta voff
 lda cn+1
 jsr @one
 lda rps+4
 sta rp
 lda rps+5
 sta rp+1
 lda #16
 sta voff
 lda cn+2
 jsr @one
 ldx #15
@r: lda full,x      ; palette + 1
 beq @first
 cmp full+16,x
 beq @both
 ldy full+16,x
 beq @a
 cmp full+16,x     ; two that fill it: the first in order
 bcc @both
 tya
@both: tay
 dey
 lda #0
 sta full,x
 sta full+16,x
@set: lda palpg,y
 sta pg,x
 lda pal64,y
 sta pq,x
 dex
 bpl @r
 rts
@first: ldy full+16,x
 beq @count
 bne @b
@a: tay
@b: lda #0            ; one that fills it: 8 votes at once
 sta full,x
 sta full+16,x
 txa
 clc
 adc pal16-1,y
 tay
 lda votes,y
 clc
 adc #8
 sta votes,y
@count: ldy #0
 lda votes,x
 cmp votes+16,x
 bcs :+
 lda votes+16,x
 iny
: cmp votes+32,x
 bcs :+
 lda votes+32,x
 ldy #2
: cmp votes+48,x
 bcs :+
 ldy #3
: lda #0
 sta votes,x
 sta votes+16,x
 sta votes+32,x
 sta votes+48,x
 beq @set
@one: bne *+5
 jmp @no
 sta vn
 lda #0
 sta vk
@s: ldy vk
 lda (rp),y
 sta ve
 iny
 lda (rp),y
 bne @t
 iny
 iny
 lda (rp),y
 tax
 lda fpt,x
 bpl @p
@t: iny
 iny
 lda (rp),y
 and #3
@p: sta vp
 tax
 lda pal16,x
 sta cq
 tya
 clc
 adc #5
 tay
 adc #1
 sta vk
 lda (rp),y
 sta vc
 and #7
 beq @whole
 lda vc
 lsr
 lsr
 lsr
 ora cq
 tax
 lda vc
 ora #7
 clc
 adc #1
 cmp ve
 bcs @end
 tay
 sbc vc            ; carry clear: one less
 sec
 adc votes,x
 sta votes,x
 sty vc
@whole: lda ve
 lsr
 lsr
 lsr
 ora voff
 sta cq
 lda vc
 lsr
 lsr
 lsr
 ora voff
 tax
 lda ve
 bpl :+
 lda voff
 clc
 adc #16
 sta cq
: ldy vp
 iny
 tya
 jmp :++
: sta full,x
 inx
: cpx cq
 bcc :--
 lda ve
 and #7
 beq @next
 sta vc
 lda ve
 lsr
 lsr
 lsr
 ldy vp
 clc
 adc pal16,y
 tax
 lda vc
 clc
 adc votes,x
 sta votes,x
 bcc @next
@end: lda ve
 sec
 sbc vc
 clc
 adc votes,x
 sta votes,x
@next: dec vn
 beq *+5
 jmp @s
@no: rts
palpg: .byte $A0,$B0,$C0,$D0
pal64: .byte 0,$40,$80,$C0
pal16: .byte 0,16,32,48
.code
; ---- the screen. Lines 14-199 are drawn; the rest of the time tiles go to the video memory
top: lda #0        ; ask for the line under the view, then for the one under the panel
 sta irqn
 lda #130          ; counted from line 14, where the screen comes on after sending tiles
 sta $5203
 lda #172
 sta second
 lda #$80
 sta $5204
 rts
nmi: inc vblank
 rti
irq: pha
 txa
 pha
 tya
 pha
 lda $5204
 lda irqn
 beq *+5
 jmp bottom
 lda #$08          ; no weapon over the panel
 sta $2001
 inc irqn
 lda second
 sta $5203
 lda flag
 cmp #2
 beq :+
 jmp buttons
: lda #1
 sta $5113
 ldx #25
 lda glowp
 sta glowc
@r:
.repeat 16,I
 lda newex+I*26,x
 sta $5c00+(I+2)*32+3,x
.endrepeat
 dex
 bmi :+
 jmp @r
: lda #0
 sta flag
buttons:           ; how long each is held, for the next image
 ldx #1
 stx $4016
 dex
 stx $4016
.repeat 8
 lda $4016
 lsr
 rol pad
.endrepeat
 ldy pside
 lda pad           ; START with SELECT held gives the weapons (guns.s) and opens nothing: as if it was already down
 and #$20
 lsr
 ora oldpad
 eor #$ff
 and pad
 ldx hidx,y
 ora hits,x
 sta hits,x
 lda pad
 sta oldpad
 beq out           ; A = pad
 ldx pside
@h: lsr
 bcc :+
 inc held,x
: inx
 cmp #0
 bne @h
out: lda b3
 sta $5113
 pla
 tay
 pla
 tax
 pla
 rti
; three pages a frame: two before the vblank, one after it. With nothing to send they are the squares of the panel that change, so that the time is the same
bottom:
 lda flag
 cmp #1
 beq :+
 lda gld           ; tiles of a weapon to send
 bne :+
 lda glowc         ; or a colour
 cmp glowl
 bne :+
 lda pand
 beq *+7
 dec pand
 bpl :+            ; the panel has changed: its squares go
 inc frames        ; nothing to send: the screen stays on, and the time is for the game
 lda #$18
 sta $2001
 jsr top
 lda #144
 sta $5203
 lda #186
 sta second
 jmp heard
:
 lda #0            ; the screen off first: near the end of the line the console would copy two sprites over two others
 sta $2001
 bit $2002
 nop
 sta vblank
 lda #1
 sta $5114
 sta $5113
 jsr page
 jsr page
 lda extra
 beq manye
 jmp many
manye: lda vblank
 beq manye
 inc frames
 lda #0
 sta $2003
 ldx #$3f          ; black, or for a moment dark yellow
 stx $2006
 sta $2006
 ldx back
 stx $2007
 ldx #$3f
 stx $2006
 ldy #10           ; blue and green of the third palette, or bright for the BFG and the plasma
 sty $2006
 ldy glowc
 sty glowl
 lda glowt,y
 sta $2007
 lda glowt+3,y
 sta $2007
 stx $2006
 lda #$11          ; the sprites: the colours of the weapon in the hand
 sta $2006
 ldx #0
: lda gpal,x
 sta $2007
 inx
 cpx #15
 bne :-
 lda #2
 sta $4014
 jsr page
 lda b8
 sta $5114
 lda #6
 sta $5123
 lda #7
 sta $5127
 ldy #WAIT
: dey
 bne :-
 lda #0            ; line 14 comes next
 sta $2006
 lda #14
 sta $2005
 lda #0
 sta $2005
 lda #$20
 sta $2006
 lda #$18
 sta $2001
 lda #0            ; and a frame that follows by itself begins from its first line
 sta $2005
 sta $2005
 sta $2006
 bit $2002
 jsr top
heard: lda #GUNB     ; the weapon
 sta $5114
 lda #GUNRAM       ; out puts back the other one
 sta $5113
 jsr gun
 lda #SNDB     ; music and effects, once a frame
 sta $5114
 jsr sound
 lda b8
 sta $5114
 jmp out
many: sta exn       ; the emulator's screen and sound wait from here to manye
: jsr page
 dec exn
 bne :-
 jmp manye
page:              ; always the same time
 lda flag
 cmp #1
 beq :+
 lda gld
 bne pageg
 lda #4
 sta $512b
 lda #PANRAM
 sta $5114
 lda panp
 clc
 adc #1
 and #3
 sta panp
 ora #8
 sta $2006
 lda #0
 sta $2006
 lda panp
 ora #$80
 nop
 nop
 nop
 nop
 nop
 jmp send
: lda part
 lsr
 lsr
 lsr
 lsr
 ldx half
 beq :+
 ora #2
: sta $512b
 lda part
 and #15
 sta $2006
 lda #0
 sta $2006
 lda part
 ora #$80
 pha
 inc part
 lda part
 cmp #26
 bne :+
 inc flag
: pla
 jmp send
pageg: lda #6        ; the first half of the tiles of the sprites
 sta $512b
 dec gld
 lda gldb
 sta $5114
 lda gld
 sta $2006
 ldx #0
 stx $2006
 clc
 adc glds
 nop
 nop
 nop
 nop
 nop
 nop
 jmp send
gsprites: sta $5114  ; the sprites of a picture of the weapon, from its bank: for guns.s
 ldy #0
@s: lda (0),y
 clc
 adc gy
 cmp #143          ; under the view
 bcc :+
 lda #$F8
: sta $200,y
 iny
.repeat 3
 lda (0),y
 sta $200,y
 iny
.endrepeat
 cpy gt
 bne @s
 lda #GUNB
 sta $5114
 rts
glowt: .byte $02,$31,$39, $0A,$0A,$0A ; nothing, plasma, BFG: always in the blue, so that the slime stays green
fxget: lda #GUNB
 sta $5114
 ldy #3
: lda (0),y
 sta fxb,y
 dey
 bpl :-
 lda #SNDB
 sta $5114
 rts
hidx: .byte 0,0,0,0,0,0,0,0,1
.include "view.s"
.include "aim.s"
.include "walk.s"
.include "events.s"
.include "mind.s"
.segment "VEC"
 .word nmi,reset,irq
