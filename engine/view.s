; NDooM - what is seen from where the player stands: the tree of the map from near to far, each wall clipped and projected,
; and for each of the 104 columns the strips to draw. Distances in quarters of a unit, 90 degrees of view.
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
NX=$C000
NY=$C200
NDX=$C400
NDY=$C600
NR=$C800
NL=$C900
NK=$CA00
SC=$CB00
SPL_=$CC00
SPH_=$CD00
SSEC=$CE00
BOX=$CF00
VXL=$C000
VXH=VXL+468
VYL=VXH+468
VYH=VYL+468
SEGB=$80|123
SIDB=$80|124
NODB=$80|125
.segment "GEO"
.align 256
Tl: .incbin "geo.bin",0,1024
Th=Tl+512
QS: .incbin "geo.bin",3328,256
.macro COPY from,to,n
.repeat n,I
 lda from+I
 sta to+I
.endrepeat
.endmacro
.macro COPY_ps
 lda ps
 sta vs0,x
 lda ps+1
 sta vs1,x
 lda ps+2
 sta vs2,x
.endmacro
.macro NEG24 va
 sec
.repeat 3,I
 lda #0
 sbc va+I
 sta va+I
.endrepeat
.endmacro
; sine of the angle, A = quadrants to add -> A = size, Y = sign ($80 minus)
trig: clc
 adc angh
 and #3
 tay
 lsr
 bcs @odd
 ldx angl
 lda QS,x
 jmp @s
@odd: lda #0
 sec
 sbc angl
 tax
 lda QS,x
 cpx #0
 bne @s
 lda #$ff
@s: pha
 lda #0
 cpy #2
 bcc :+
 lda #$80
: tay
 pla
 rts
view:
 lda #0
 jsr trig
 sta sinm
 sty sins
 lda #1
 jsr trig
 sta cosm
 sty coss
 ldx #103
: lda #0
 sta topc,x
 sta ns,x
 lda #128
 sta botc,x
 dex
 bpl :-
 lda #104
 sta nopen
 lda fine
 cmp #2
 bne @wipe
 ldx #CACHE-1      ; the right halves: the corners are the ones of the left halves, moved by half a pixel
@move: lda vkey,x
 cmp #$ff
 beq @m
 lda vfl,x
 bne @m
 lda vcl,x
 sec
 sbc #128
 sta vcl,x
 bcs :+
 dec vch,x
: lda vcl,x
 clc
 adc #127
 lda vch,x
 adc #0
 sta vcx,x
@m: dex
 bpl @move
 bmi @kept
@wipe: lda #$ff
 ldx #CACHE-1
: sta vkey,x
 dex
 bpl :-
@kept:
 ; position in quarters
 lda pxl
 sta pxq
 lda pxh
 asl pxq
 rol
 asl pxq
 rol
 sta pxq+1
 lda pyl
 sta pyq
 lda pyh
 asl pyq
 rol
 asl pyq
 rol
 sta pyq+1
 COPY pxl,qx,2
 COPY pyl,qy,2
 jsr boxes
 ; what can be seen from this place
 lda sub
 asl
 lda #0
 rol
 ora #$80|118
 sta b8
 sta $5114
 lda sub
 and #$7f
 lsr
 lsr
 ora #$80
 sta p1_+1
 lda sub
 lsr
 ror
 ror
 and #$c0
 sta p1_
 ldy #63
: lda (p1_),y
 sta pv,y
 dey
 bpl :-
 lda #COLB
 sta $5116
 jsr tclear
 lda #0
 sta stk
 ldx #235
node: jsr seen
 beq pop
 lda #NODB
 sta $5116
 jsr boxn
 bcs pop
 jsr sideq         ; A = 0 right, 1 left; X = node
 ldy stk
 lsr
 bcs @left
 lda NL,x
 sta stid,y
 lda NK,x
 asl
 and #$80
 sta stlf,y
 inc stk
 lda NK,x
 pha
 lda NR,x
 tax
 pla
 bpl node
 bmi leaf
@left: lda NR,x
 sta stid,y
 lda NK,x
 and #$80
 sta stlf,y
 inc stk
 lda NK,x
 pha
 lda NL,x
 tax
 pla
 asl
 bpl node
leaf: jsr seenl
 beq pop
 jsr tleaf         ; monsters and objects in it, before its walls
 jsr zone
 lda nopen
 beq vdone
pop: ldy stk
 beq vdone
 dey
 sty stk
 ldx stid,y
 lda stlf,y
 bmi leaf
 jmp node
vdone: rts
seenl: txa
 and #7
 tay
 lda bits,y
 sta t0_
 txa
 lsr
 lsr
 lsr
 tay
 lda pv+32,y
 and t0_
 rts
seen: txa
 and #7
 tay
 lda bits,y
 sta t0_
 txa
 lsr
 lsr
 lsr
 tay
 lda pv,y
 and t0_
 rts
bits: .byte 1,2,4,8,16,32,64,128
; the walls of a zone
zone: lda #NODB
 sta $5116
 jsr boxz
 bcc :+
 rts
: lda SC,x
 sta nseg
 lda SPL_,x
 sta segp
 lda SPH_,x
 sta segp+1
@l: lda #SEGB
 sta $5116
 ldy #3
 lda (segp),y
 sta sg+3
 ldy #0            ; its first corner
 lsr
 lda (segp),y
 sta sg
 tax
 lda sg+3          ; walls along x or y are seen from one side only
 and #$70
 bne :+
 jmp @see
: bcs @high
 cmp #$20
 beq @x1
 bcs @y
 lda VXL,x
 cmp pxq
 lda VXH,x
 sbc pxq+1
 bmi @see
 bpl @n
@x1: lda pxq
 cmp VXL,x
 lda pxq+1
 sbc VXH,x
 bmi @see
 bpl @n
@y: cmp #$40
 beq @y1
 lda VYL,x
 cmp pyq
 lda VYH,x
 sbc pyq+1
 bmi @see
 bpl @n
@y1: lda pyq
 cmp VYL,x
 lda pyq+1
 sbc VYH,x
 bmi @see
 bpl @n
@high: cmp #$20
 beq @x1h
 bcs @yh
 lda VXL+256,x
 cmp pxq
 lda VXH+256,x
 sbc pxq+1
 bmi @see
 bpl @n
@x1h: lda pxq
 cmp VXL+256,x
 lda pxq+1
 sbc VXH+256,x
 bmi @see
 bpl @n
@yh: cmp #$40
 beq @y1h
 lda VYL+256,x
 cmp pyq
 lda VYH+256,x
 sbc pyq+1
 bmi @see
 bpl @n
@y1h: lda pyq
 cmp VYL+256,x
 lda pyq+1
 sbc VYH+256,x
 bpl @n
@see: jsr wall
 lda nopen
 beq @o
@n: lda segp
 clc
 adc #8
 sta segp
 bcc :+
 inc segp+1
: dec nseg
 beq @o
 jmp @l
@o: rts
; ---- is a box out of the view? For each side of the view, the corner of the box that is most inside: carry set when even that is out
.macro SIDEOF t1,t2,c,f1,f2
.local pos,mix,in
 lda (t1),y
 sec
 sbc bxc+c
 bcs pos
 eor #$ff
 adc #1
 sta $5205
 lda f1
 sta $5206
 lda $5206
 sta t0_
 lda (t2),y
 sec
 sbc bxc+c+2
 bcs mix
 eor #$ff
 adc #1
 sta $5205
 lda f2
 sta $5206
 lda $5206
 adc t0_
 bcs *+6
 cmp #2
 bcc in
 sec
 rts
mix: sta $5205
 lda f2
 sta $5206
 lda t0_
 sbc $5206
 bcc in
 cmp #2
 bcc in
 rts
pos: sta t1_
 lda (t2),y
 sec
 sbc bxc+c+2
 bcs in
 eor #$ff
 adc #1
 sta $5205
 lda f2
 sta $5206
 lda $5206
 sta t0_
 lda t1_
 sta $5205
 lda f1
 sta $5206
 lda t0_
 sec
 sbc $5206
 bcc in
 cmp #2
 bcc in
 rts
in:
.endmacro
boxn: txa
 tay
 SIDEOF bxp,bxp+2,0,mda,mdb
 SIDEOF bxp+4,bxp+6,4,mdb,mda
 clc
 rts
boxz: txa
 tay
 SIDEOF bxp+8,bxp+10,0,mda,mdb
 SIDEOF bxp+12,bxp+14,4,mdb,mda
 clc
 rts
; the sides of the view for this image: (a,b) and (-b,a), with a = sine + cosine, b = sine - cosine, halved
boxes: lda coss
 jsr @sum
 stx mda
 sty sga
 lda coss
 eor #$80
 jsr @sum
 stx mdb
 sty sgb
 lda pxq           ; place by 32 units: (x + 768) / 32
 asl
 lda pxq+1
 rol
 clc
 adc #24
 sta t2_
 lda pyq
 asl
 lda pyq+1
 rol
 clc
 adc #152
 sta t3_
 ldx #15
 lda #0
: sta bxp,x
 dex
 bpl :-
 ldx #0
 lda sga
 jsr @x
 ldx #2
 lda sgb
 jsr @y
 ldx #4
 lda sgb
 eor #$80
 jsr @x
 ldx #6
 lda sga
@y: ldy t3_
 asl
 lda #>BOX+2
 bne @set
@x: ldy t2_
 asl
 lda #>BOX
@set: adc #0        ; the second table when the side looks the other way
 sta bxp+1,x
 pha
 clc
 adc #4
 sta bxp+9,x
 .assert (>BOX)&1,error
 pla
 lsr
 tya
 bcs :+
 lda #254
 sbc #0            ; carry clear: 253, and one back
 sty t0_
 sec
 sbc t0_
 clc
 adc #1
: sta bxc,x
 rts
; sine and a cosine with sign A -> X = half the size of the sum, Y = sign
@sum: sta t0_
 eor sins
 bmi @opp
 lda sinm
 clc
 adc cosm
 ror
 tax
 ldy sins
 rts
@opp: lda sinm
 sec
 sbc cosm
 bcs :+
 eor #$ff
 adc #1
 lsr
 tax
 ldy t0_
 rts
: lsr
 tax
 ldy sins
 rts
; ---- a corner. X = low part of its number, A = high part -> X = its place in the memory of corners already seen
corner: sta t1_
 stx t0_
 txa
 and #<~(CACHE-1)
 ora t1_
 sta t2_
 txa
 and #CACHE-1
 tax
 lda t2_
 cmp vkey,x
 bne :+
 rts
: sta vkey,x
 stx slot
 ldy #0
 sty uu
 sty uu+1
 sty zz
 sty zz+1
 ldy t0_
 lda t1_
 bne :+
 lda VXL,y
 sec
 sbc pxq
 sta ma
 lda VXH,y
 sbc pxq+1
 sta ma+1
 lda VYL,y
 sec
 sbc pyq
 sta mb
 lda VYH,y
 sbc pyq+1
 jmp :++
: lda VXL+256,y
 sec
 sbc pxq
 sta ma
 lda VXH+256,y
 sbc pxq+1
 sta ma+1
 lda VYL+256,y
 sec
 sbc pyq
 sta mb
 lda VYH+256,y
 sbc pyq+1
: sta mb+1
 jsr turn
 lda uu
 sta vul,x
 lda uu+1
 sta vuh,x
 lda zz
 sta vzl,x
 lda zz+1
 sta vzh,x
 jsr edges         ; left and right of the view
 lda #0
 bit el+1
 bpl :+
 ora #$80
: bit er+1
 bpl :+
 ora #$40
: sta vfl,x
 beq :+
 rts
: lda uu+1
 bpl :+
 sec
 lda #0
 sbc uu
 sta tu
 lda #0
 sbc uu+1
 sta tu+1
 jmp :++
: sta tu+1
 lda uu
 sta tu
: lda zz
 sta tz
 lda zz+1
 sta tz+1
 jsr persp
 ldx slot
 COPY_ps
 ; column = 52 +- u * t / 65536
 lda tu
 sta ma
 lda tu+1
 sta ma+1
 jsr umul
 ldx slot
 lda vuh,x
 bmi :+
 lda mr+3
 clc
 adc #52
 sta vch,x
 lda mr+2
 sta vcl,x
 jmp :++
: sec
 lda #0
 sbc mr+2
 sta vcl,x
 lda #52
 sbc mr+3
 sta vch,x
 lda vcl,x
: clc
 lda vcl,x
 adc bias
 sta vcl,x
 lda vch,x
 adc bias+1
 sta vch,x
 lda vcl,x
 clc               ; first column whose middle is on the right of it
 adc #127
 lda vch,x
 adc #0
 sta vcx,x
 rts
turn:
 ; u = dx*sin - dy*cos, z = dx*cos + dy*sin
.macro ROT v,m,s,acc,inv
.local plus,out,pos
 lda v+1
 eor s
.if inv
 eor #$80
.endif
 sta t3_
 lda v+1
 bpl pos
 sec
 lda #0
 sbc v
 sta $5205
 lda m
 sta $5206
 lda $5206
 sta t4_
 lda #0
 sbc v+1
 sta $5205
 jmp out
pos: sta t4_
 lda v
 sta $5205
 lda m
 sta $5206
 ldy $5206
 lda t4_
 sty t4_
 sta $5205
out: lda $5205
 clc
 adc t4_
 sta t4_
 lda $5206
 adc #0
 sta t5_
 lda t3_
 bpl plus
 lda acc
 sec
 sbc t4_
 sta acc
 lda acc+1
 sbc t5_
 sta acc+1
 jmp :+
plus: lda acc
 clc
 adc t4_
 sta acc
 lda acc+1
 adc t5_
 sta acc+1
:
.endmacro
 ROT ma,sinm,sins,uu,0
 ROT mb,cosm,coss,uu,1
 ROT ma,cosm,coss,zz,0
 ROT mb,sinm,sins,zz,0
 rts
; el = (u + z) / 2, er = (z - u) / 2
edges: lda uu+1
 cmp #$80
 ror
 sta t5_
 lda uu
 ror
 sta t4_
 lda zz+1
 cmp #$80
 ror
 sta t3_
 lda zz
 ror
 sta t2_
 clc
 adc t4_
 sta el
 lda t3_
 adc t5_
 sta el+1
 lda t2_
 sec
 sbc t4_
 sta er
 lda t3_
 sbc t5_
 sta er+1
 rts
; tz = distance (and tu, which follows it) -> ps = lines for each unit of height, 8.16; mb = the reciprocal used
persp: ldy #0
 lda tz+1
 bne :+
 lda tz
 cmp #16
 bcs :++
 lda #16
 sta tz
 bne :++
: 
: lda tz+1
: cmp #$40
 bcs :+
 asl tz
 rol
 asl tu
 rol tu+1
 iny
 bne :-
: sta tz+1
 jsr index
 bcs :+
 lda Tl,x
 sta mb
 lda Th,x
 bcc :++
: lda Tl+256,x
 sta mb
 lda Th+256,x
: sta mb+1
 sta ps+1
 lda mb
 sta ps
 lda #0
 sta ps+2
 cpy #5
 beq @o
 bcs @up
: lsr ps+1
 ror ps
 iny
 cpy #5
 bne :-
@o: rts
@up: asl ps
 rol ps+1
 rol ps+2
 dey
 cpy #5
 bne @up
 rts
index: lda tz      ; ten bits of tz, the first is 1 -> X, carry
 lsr
 lsr
 lsr
 lsr
 lsr
 sta t0_
 lda tz+1
 asl
 asl
 asl
 ora t0_
 tax
 lda tz+1
 and #$20
 cmp #$20
 rts
; mr = ma * mb, 16 x 16 bits
umul: lda ma
 sta $5205
 lda mb
 sta $5206
 lda $5205
 sta mr
 lda $5206
 sta mr+1
 lda mb+1
 sta $5206
 lda $5205
 clc
 adc mr+1
 sta mr+1
 lda $5206
 adc #0
 sta mr+2
 lda ma+1
 sta $5205
 lda $5205
 clc
 adc mr+2
 sta mr+2
 lda $5206
 adc #0
 sta mr+3
 lda mb
 sta $5206
 lda $5205
 clc
 adc mr+1
 sta mr+1
 lda $5206
 adc mr+2
 sta mr+2
 bcc :+
 inc mr+3
: rts
; mr (40 bits) = m3 (24) * mb (16)
umul3: lda m3+2
 sta ma+1
 lda m3+1
 sta ma
 jsr umul
 lda mr+3
 sta mr+4
 lda mr+2
 sta mr+3
 lda mr+1
 sta mr+2
 lda mr
 sta mr+1
 lda m3
 sta $5205
 lda mb
 sta $5206
 lda $5205
 sta mr
 lda $5206
 clc
 adc mr+1
 sta mr+1
 bcc :+
 inc mr+2
 bne :+
 inc mr+3
 bne :+
 inc mr+4
: lda mb+1
 sta $5206
 lda $5205
 clc
 adc mr+1
 sta mr+1
 lda $5206
 adc mr+2
 sta mr+2
 bcc :+
 inc mr+3
 bne :+
 inc mr+4
: rts
; quotient ma / mb as a fraction of 65536, ma < mb -> mb
frac: lda #0
 sta t0_
 sta t1_
 ldy #16
@l: asl ma
 rol ma+1
 bcs @s
 lda ma
 cmp mb
 lda ma+1
 sbc mb+1
 bcc @n
@s: lda ma
 sec
 sbc mb
 sta ma
 lda ma+1
 sbc mb+1
 sta ma+1
 sec
@n: rol t0_
 rol t1_
 dey
 bne @l
 lda t0_
 sta mb
 lda t1_
 sta mb+1
 rts
; ---- a wall
.macro GETP ca_,sa_
 lda vcl,x
 sta ca_
 lda vch,x
 sta ca_+1
 lda vs0,x
 sta sa_
 lda vs1,x
 sta sa_+1
 lda vs2,x
 sta sa_+2
.endmacro
.macro GETC ua_,za_,ca_,sa_
 lda vul,x
 sta ua_
 lda vuh,x
 sta ua_+1
 lda vzl,x
 sta za_
 lda vzh,x
 sta za_+1
 GETP ca_,sa_
.endmacro
rest47: ldy #4      ; the rest of the wall: place on the picture, length
 lda (segp),y
 sta sg+4
 iny
 lda (segp),y
 sta sg+5
 iny
 lda (segp),y
 sta sg+6
 iny
 lda (segp),y
 sta sg+7
 rts
; is any column from x1 to x2 still open? carry clear: yes
openc: ldx x1
: lda topc,x
 cmp botc,x
 bcc :+
 inx
 cpx x2
 bne :-
: rts
wall:
 lda sg+3
 and #1
 jsr corner        ; X is its first corner already
 lda vfl,x
 sta fa
 cmp #$40
 bne :+
 rts
: stx ia
 ldy #2
 lda (segp),y
 sta sg+2
 dey
 lda (segp),y
 tay
 and #CACHE-1
 cmp ia
 bne :+
 lda vul,x
 sta vul+CACHE
 lda vuh,x
 sta vuh+CACHE
 lda vzl,x
 sta vzl+CACHE
 lda vzh,x
 sta vzh+CACHE
 lda vcl,x
 sta vcl+CACHE
 lda vch,x
 sta vch+CACHE
 lda vs0,x
 sta vs0+CACHE
 lda vs1,x
 sta vs1+CACHE
 lda vs2,x
 sta vs2+CACHE
 lda vcx,x
 sta vcx+CACHE
 lda #CACHE       ; the second one would take its place
 sta ia
: tya
 tax
 lda sg+3
 lsr
 and #1
 jsr corner
 stx ib
 lda vfl,x
 sta fb
 cmp #$80
 bne *+5
 jmp @no
 ora fa
 beq @in
 lda fa
 beq :+            ; from inside to behind can be; from the side to behind cannot
 lda fb
 cmp #$c0
 beq @no
 lda fa
 cmp #$c0
 bne :+
 lda fb
 bne @no
: ldx ia
 GETC ua,za,ca,sa
 ldx ib
 GETC ub,zb,cb,sb
 jsr facing
 bcs @no
 jsr rest47
 jmp clipa
@no: rts
@in: ldy ia
 lda vcx,y
 sta x1
 lda vcx,x
 cmp #105
 bcs @no
 sta x2
 lda x1
 cmp x2
 bcs @no
 jsr openc
 bcs @no
 jsr rest47
 ldx ia
 GETP ca,sa
 ldx ib
 GETP cb,sb
 lda #0
 sta wa
 sta wa+1
 sta wb
 sta wb+1
 jmp accept
; carry clear when the first corner is on the left of the second one: u1*z2 < u2*z1
facing: COPY ua,ma,2
 COPY zb,mb,2
 jsr smul
 COPY mr,mq,4
 COPY ub,ma,2
 COPY za,mb,2
 jsr smul
 lda mq
 cmp mr
 lda mq+1
 sbc mr+1
 lda mq+2
 sbc mr+2
 lda mq+3
 sbc mr+3
 bvc :+
 eor #$80
: asl
 bcs :+
 sec
 rts
: clc
 rts
smul: lda ma+1     ; signed
 eor mb+1
 php
 lda ma+1
 bpl :+
 sec
 lda #0
 sbc ma
 sta ma
 lda #0
 sbc ma+1
 sta ma+1
: lda mb+1
 bpl :+
 sec
 lda #0
 sbc mb
 sta mb
 lda #0
 sbc mb+1
 sta mb+1
: jsr umul
 plp
 bpl :+
 sec
 .repeat 4,I
 lda #0
 sbc mr+I
 sta mr+I
 .endrepeat
: rts
; where the wall crosses the left edge, then the right one
clipa: lda #0
 sta wa
 sta wa+1
 sta wb
 sta wb+1
 COPY sa,s1,3
 COPY sb,s2,3
 lda fa
 beq clipb
 COPY ua,uu,2
 COPY za,zz,2
 jsr edges
 COPY el,q1,2
 COPY ub,uu,2
 COPY zb,zz,2
 jsr edges
 COPY el,q2,2
 COPY za,q3,2
 COPY zb,q4,2
 jsr cross
 COPY mr+2,wa,2
 COPY ps,s1,3
 lda bias
 sta ca
 lda bias+1
 sta ca+1
clipb: lda fb
 beq clipd
 COPY ub,uu,2
 COPY zb,zz,2
 jsr edges
 COPY er,q1,2
 COPY ua,uu,2
 COPY za,zz,2
 jsr edges
 COPY er,q2,2
 COPY zb,q3,2
 COPY za,q4,2
 jsr cross
 COPY mr+2,wb,2
 COPY ps,s2,3
 lda bias
 sta cb
 lda #104
 clc
 adc bias+1
 sta cb+1
clipd: COPY s1,sa,3
 COPY s2,sb,3
 jmp ends2
; q1 < 0 outside, q2 >= 0 inside; distances q3, q4 -> ps there, mr+2 = how far along the wall it is
cross: sec
 lda #0
 sbc q1
 sta ma
 lda #0
 sbc q1+1
 sta ma+1
 lda ma
 clc
 adc q2
 sta mb
 lda ma+1
 adc q2+1
 sta mb+1
 ora mb
 bne :+
 inc mb
: jsr frac
 COPY mb,q1,2
 lda q4
 sec
 sbc q3
 sta ma
 lda q4+1
 sbc q3+1
 sta ma+1
 php
 bpl :+
 sec
 lda #0
 sbc ma
 sta ma
 lda #0
 sbc ma+1
 sta ma+1
: jsr umul
 plp
 bmi :+
 lda q3
 clc
 adc mr+2
 sta tz
 lda q3+1
 adc mr+3
 sta tz+1
 jmp :++
: lda q3
 sec
 sbc mr+2
 sta tz
 lda q3+1
 sbc mr+3
 sta tz+1
: bpl :+
 lda #0
 sta tz
 sta tz+1
: jsr persp
 COPY q1,mb,2
 COPY sg+6,ma,2
 jmp umul
ends2: lda ca      ; first and last column: the ones whose middle is inside
 clc
 adc #127
 lda ca+1
 adc #0
 sta x1
 lda cb
 clc
 adc #127
 lda cb+1
 adc #0
 cmp #105
 bcs @no
 sta x2
 lda x1
 cmp x2
 bcs @no
 jsr openc
 bcc accept
@no: rts
accept:
 ; ---- its side: 12 bytes each
 lda #SIDB
 sta $5116
 lda sg+3
 lsr
 lsr
 and #3
 sta t1_
 lda sg+2
 asl
 rol t1_
 asl
 rol t1_
 sta t0_
 sta p1_
 lda t1_
 sta p1_+1
 asl t0_
 rol t1_
 lda t0_
 clc
 adc p1_
 sta p1_
 lda t1_
 adc p1_+1
 ora #$C0
 sta p1_+1
 ldy #8
: lda (p1_),y
 sta sd,y
 dey
 bpl :-
 lda #COLB
 sta $5116
 ldx sd
 stx fs
 ldy sd+1
 lda SFC,x
 sta flcol
 lda SCC,x
 sta clcol
 lda secfl,x
 sta h1
 lda secfh,x
 sta h1+1
 lda eye
 sec
 sbc h1
 sta fh
 lda eye+1
 sbc h1+1
 beq :+
 lda #0
 sta fh
: lda seccl,x
 sta h0
 lda secch,x
 sta h0+1
 lda #0
 sta isup
 sta islo
 sta solid
 cpy #255
 bne @two
 lda #1
 sta solid
 sta markc
 sta markf
 jmp @go
@two: lda secfl,y
 sta h3
 lda secfh,y
 sta h3+1
 lda seccl,y
 sta h2
 lda secch,y
 sta h2+1
 ; is there anything to draw?
 ldx #0
 lda SCC,y
 cmp clcol
 bne :+
 cmp #255
 beq @c            ; sky on both sides
 lda h2
 cmp h0
 bne :+
 lda h2+1
 cmp h0+1
 beq @c
: inx
@c: stx markc
 ldx #0
 lda SFC,y
 cmp flcol
 bne :+
 lda h3
 cmp h1
 bne :+
 lda h3+1
 cmp h1+1
 beq @f
: inx
@f: stx markf
 lda SCC,y
 and clcol
 cmp #255
 beq :+
 lda h2
 cmp h0
 lda h2+1
 sbc h0+1
 bvc *+4
 eor #$80
 bpl :+
 inc isup
: lda h1
 cmp h3
 lda h1+1
 sbc h3+1
 bvc *+4
 eor #$80
 bpl :+
 inc islo
: lda markc
 ora markf
 ora isup
 ora islo
 bne @go
 rts
@go: jmp setup
.include "seen.s"
.include "get.s"
.include "moves.s"
.segment "COLS"      ; ---- a wall to be drawn, and its columns. In place of the map, at $C000
Rl: .incbin "geo.bin",1024,2048
Rh=Rl+512
LT=Rl+1024
R2: .incbin "geo.bin",3072,256
SKYX: .incbin "geo.bin",3584,256
sh5: .repeat 256,I
 .byte I/32
.endrepeat
hi8: .repeat 16,I
 .byte $80|(I*8)
.endrepeat
setup:
 ; ---- how all of it changes from a column to the next
 lda cb
 sec
 sbc ca
 sta tz
 lda cb+1
 sbc ca+1
 sta tz+1
 ora tz
 bne :+
 inc tz
: ldy #0
 lda tz+1
: cmp #$40
 bcs :+
 asl tz
 rol
 iny
 bne :-
: sta tz+1
 sty rk
 jsr index
 bcs :+
 lda Rl,x
 sta rn
 lda Rh,x
 bcc :++
: lda Rl+256,x
 sta rn
 lda Rh+256,x
: sta rn+1
 lda #128          ; from the end of the wall to the middle of its first column
 sec
 sbc ca
 sta fx
 ; ds = (sb - sa) / columns
 sec
 .repeat 3,I
 lda sb+I
 sbc sa+I
 sta m3+I
 .endrepeat
 php
 bcs :+
 NEG24 m3
: jsr divn
 plp
 bcs :+
 NEG24 m3
: COPY m3,ds,3
 jsr mulf
 .repeat 3,I
 lda sa+I
 .if I=0
 clc
 .endif
 adc m3+I
 sta ss+I
 .endrepeat
 bit ss+2
 bpl :+
 lda #0
 sta ss
 sta ss+1
 sta ss+2
: ; ---- lines of floor and ceiling
 ldx #0
 jsr line
 ldx #2
 jsr line
 lda isup
 beq :+
 ldx #4
 jsr line
: lda islo
 beq :+
 ldx #6
 jsr line
: lda solid
 ora isup
 ora islo
 bne :+
 jmp columns
: ; ---- pictures: the scale moves up until its first byte is 64-127, with exponent ek
 lda sb+2          ; the larger of the two ends
 cmp sa+2
 bne :+
 lda sb+1
 cmp sa+1
: bcs :+
 COPY sa,s1,3
 jmp :++
: COPY sb,s1,3
: lda #0
 sta ek
 lda s1+2
 bne @sh
 lda s1+1
 sta s1+2
 lda s1
 sta s1+1
 lda #0
 sta s1
 lda sb+1
 sta sb+2
 lda sb
 sta sb+1
 lda #0
 sta sb
 lda ss+1
 sta ss+2
 lda ss
 sta ss+1
 lda #0
 sta ss
 lda ds+1
 sta ds+2
 lda ds
 sta ds+1
 lda #0
 sta ds
 lda #8
 sta ek
@sh: lda s1+2
 cmp #64
 bcs @ok
 asl s1
 rol s1+1
 rol s1+2
 asl sb
 rol sb+1
 rol sb+2
 asl ss
 rol ss+1
 rol ss+2
 asl ds
 rol ds+1
 rol ds+2
 inc ek
 jmp @sh
@ok: lda sg+6      ; length seen
 sec
 sbc wa
 sta mb
 lda sg+7
 sbc wa+1
 sta mb+1
 lda mb
 sec
 sbc wb
 sta mb
 lda mb+1
 sbc wb+1
 sta mb+1
 bpl :+
 lda #0
 sta mb
 sta mb+1
: COPY sb,m3,3
 jsr umul3
 lsr mr+4
 ror mr+3
 ror mr+2
 ror mr+1
 lsr mr+4
 ror mr+3
 ror mr+2
 ror mr+1
 COPY mr+1,m3,3
 jsr divn
 COPY m3,dv,3
 jsr mulf
 COPY m3,vv,3
 lda sg+4          ; where the picture starts, in columns of 2 units
 clc
 adc wa
 sta t0_
 lda sg+5
 adc wa+1
 lsr
 lda t0_
 ror
 sta tcb
 lda sd+2          ; the light, by distance
 and #1
 asl
 asl
 asl
 ldx fs
 ora SLI,x
 sta t0_
 lsr
 lsr
 clc
 adc #>LT
 sta ltp+1
 lda t0_
 lsr
 ror
 ror
 and #$c0
 sta ltp
 ; pictures, and height of the first row of each less the eye
.macro PIC slot,which
 ldy sd+which
 lda tsl,y
 sta plo+slot
 lda tsh,y
 sta phi+slot
 lda tmask,y
 sta pmk+slot
 lda tpal,y
 sta ppl+slot
.endmacro
 PIC 0,3
 PIC 1,5
 PIC 2,7
 lda sd+2
 and #2
 beq :+
 lda h2
 jmp :++
: lda h0
: clc
 adc sd+4
 sec
 sbc eye
 sta pro
 lda sd+2
 and #4
 bne :+
 lda h0
 jmp :++
: lda h3
: clc
 adc sd+6
 sec
 sbc eye
 sta pro+1
 lda sd+2
 and #8
 beq :+
 lda h1
 jmp :++
: lda h0
: clc
 adc sd+8
 sec
 sbc eye
 sta pro+2
 jmp columns
; m3 / columns: m3 * rn >> (22 - rk)
divn: COPY rn,mb,2
 jsr umul3
 COPY mr+2,m3,3
 ldy rk
 cpy #6
 beq @o
 bcs @l
: lsr m3+2
 ror m3+1
 ror m3
 iny
 cpy #6
 bne :-
@o: rts
@l: asl m3
 rol m3+1
 rol m3+2
 dey
 cpy #6
 bne @l
 rts
; m3 = m3 * fx / 256, with its sign
mulf: lda m3+2
 sta t3_
 bpl :+
 NEG24 m3
: lda fx
 sta $5205
 lda m3
 sta $5206
 lda $5206
 sta m3
 lda m3+1
 sta $5206
 lda $5205
 clc
 adc m3
 sta m3
 lda $5206
 adc #0
 sta m3+1
 lda m3+2
 sta $5206
 lda $5205
 clc
 adc m3+1
 sta m3+1
 lda $5206
 adc #0
 sta m3+2
 bit t3_
 bpl :+
 NEG24 m3
: rts
; line of height h0-h3 (X = 0,2,4,6): row in ly, step in ld, 3 bytes each
line: lda xt,x
 sta slot
 lda h0,x
 sec
 sbc eye
 sta q1
 lda h0+1,x
 sbc eye+1
 sta q1+1
 sta q2
 bpl :+
 sec
 lda #0
 sbc q1
 sta q1
 lda #0
 sbc q1+1
 sta q1+1
: COPY ss,m3,3
 jsr mulh
 ldx slot
 bit q2
 bmi :+
 sec               ; above the eye: up from the horizon
 lda #$7f
 sbc m3
 sta ly,x
 lda #64
 sbc m3+1
 sta ly+1,x
 lda #0
 sbc m3+2
 sta ly+2,x
 jmp :++
: clc
 lda #$7f
 adc m3
 sta ly,x
 lda #64
 adc m3+1
 sta ly+1,x
 lda #0
 adc m3+2
 sta ly+2,x
: COPY ds,m3,3
 lda ds+2
 eor q2
 sta q2+1          ; a nearer wall goes away from the horizon
 bit ds+2
 bpl :+
 NEG24 m3
: jsr mulh
 ldx slot
 bit q2+1
 bmi :+
 NEG24 m3
: lda m3
 sta ld,x
 lda m3+1
 sta ld+1,x
 lda m3+2
 sta ld+2,x
 rts
xt: .byte 0,0,3,0,6,0,9
; m3 = m3 * q1 / 256 (q1 < 512)
mulh: COPY m3,mb,3
 lda q1
 sta $5205
 lda mb
 sta $5206
 lda $5206
 sta m3
 lda mb+1
 sta $5206
 lda $5205
 clc
 adc m3
 sta m3
 lda $5206
 adc #0
 sta m3+1
 lda mb+2
 sta $5206
 lda $5205
 clc
 adc m3+1
 sta m3+1
 lda $5206
 adc #0
 sta m3+2
 lda q1+1
 beq :+
 clc
 .repeat 3,I
 lda m3+I
 adc mb+I
 sta m3+I
 .endrepeat
: rts
; ---- the columns of the wall
.macro ROW k           ; row of line k, 0-128
.local neg,big,ok
 lda ly+k*3+2
 bmi neg
 bne big
 lda ly+k*3+1
 bpl ok
big: lda #128
 bne ok
neg: lda #0
ok:
.endmacro
.macro PUT
 sta (sp_),y
 iny
.endmacro
.macro PLANE a0,a1,colour  ; one colour from a0 to a1
.local sk,out,full
 lda colour
 cmp #255
 beq sk
 tax
 ldy yk
 cpy #(MAXS-1)*9+1
 bcs full
 lda a1
 PUT
 lda #0
 PUT
 lda fs          ; its zone, for the drawing on it
 PUT
 txa
 PUT
 lda fh          ; height of the eyes on this floor
 PUT
 tya
 clc
 adc #3
 tay
 lda a0
 PUT
 sty yk
 jmp out
full: inc lost
 bne out
sk: lda a0
 sta e0
 lda a1
 sta e1
 jsr sky
out:
.endmacro
.macro STEP va,vb
 clc
 .repeat 3,I
 lda va+I
 adc vb+I
 sta va+I
 .endrepeat
.endmacro
columns:
 lda x1
 sta cx
column: ldx cx
 lda topc,x
 cmp botc,x
 bcc :+
 jmp next
: sta et
 lda botc,x
 sta eb
 ldy ns,x
sty yk
 lda bsl,x
 sta sp_
 lda bsh,x
 sta sp_+1
 lda cbank,x
 sta b8
 sta $5114
 lda #0
 sta gotx
 lda markc
 beq co_nc
 ROW 0
 cmp et
 beq co_nc
 bcc co_nc
 cmp eb
 bcc :+
 lda eb
: sta t6_
 PLANE et,t6_,clcol
 lda t6_
 sta et
co_nc: lda markf
 beq co_nf
 ROW 1
 cmp eb
 bcs co_nf
 cmp et
 bcs :+
 lda et
: sta t6_
 PLANE t6_,eb,flcol
 lda t6_
 sta eb
co_nf: lda et
 cmp eb
 bcs co_close
 ldy solid
 beq co_two
 sta e0
 lda eb
 sta e1
 ldx #2
 jsr picture
co_close: ldx cx
 lda yk
 sta ns,x
 lda #0
 sta topc,x
 sta botc,x
 dec nopen
 jmp next
co_two: lda isup
 beq co_nu
 ROW 2
 cmp et
 beq co_nu
 bcc co_nu
 cmp eb
 bcc :+
 lda eb
: sta e1
 lda et
 sta e0
 ldx #0
 jsr picture
 lda e1
 sta et
co_nu: lda islo
 beq co_nl
 ROW 3
 cmp eb
 bcs co_nl
 cmp et
 bcs :+
 lda et
: sta e0
 lda eb
 sta e1
 ldx #1
 jsr picture
 lda e0
 sta eb
co_nl: lda et
 cmp eb
 bcs co_close
 ldx cx
 sta topc,x
 lda eb
 sta botc,x
 lda yk
 sta ns,x
next: ldx cx
 inx
 stx cx
 cpx x2
 bcc :+
 rts
:
 STEP ly,ld
 STEP ly+3,ld+3
 lda solid
 bne @pic
 lda isup
 beq :+
 STEP ly+6,ld+6
: lda islo
 beq :+
 STEP ly+9,ld+9
: lda isup
 ora islo
 bne @pic
 jmp column
@pic: STEP ss,ds
 STEP vv,dv
 jmp column
sky: ldx cx
 lda angh
 lsr
 lda angl
 ror
 sta t0_
 lda SKYX,x      ; the sky turns with the world: the angle is added
 clc
 adc t0_
 and #127
 clc
 adc tsl+SKYT
 sta t1_
 lda tsh+SKYT
 adc #0
 tax
 ldy t1_
 lda sh5,y
 ora hi8,x
 tax
 ldy yk
 cpy #(MAXS-1)*9+1
 bcs nospace
 lda e1
 PUT
 txa
 PUT
 lda t1_
 and #31
 ora #$80
 PUT
 lda #$C0
 ora tpal+SKYT
 PUT
 lda #0
 PUT
 lda e0
 PUT
 lda #0
 PUT
 lda #1
 PUT
 lda e0
 PUT
 sty yk
 rts
nospace: inc lost
 rts
; a picture (X: 0 above, 1 below, 2 whole) from line e0 to e1
picture: lda gotx
 bne :+
 stx t7_
 jsr texel
 ldx t7_
: lda tcol         ; its page and bank
 and pmk,x
 clc
 adc plo,x
 sta t1_
 lda phi,x
 adc #0
 tay
 lda hi8,y
 ldy t1_
 ora sh5,y
 sta t2_
 ldy yk
 cpy #(MAXS-1)*9+1
 bcs nospace
 lda e1
 PUT
 lda t2_
 PUT
 lda t1_
 and #31
 ora #$80
 PUT
 lda tlight
 ora ppl,x
 PUT
 lda e0            ; row at line e0: first + (e0 - 63.5) * step
 sta $5205
 lda ts
 sta $5206
 lda $5205
 clc
 adc rb
 PUT
 lda $5206
 adc rb+1
 sta t3_
 lda ts+1
 sta $5206
 lda $5205
 clc
 adc t3_
 clc
 adc pro,x
 PUT
 lda ts
 PUT
 lda ts+1
 PUT
 lda e0
 PUT
 sty yk
 rts
; column of the picture, step and light in this column of the screen
texel: inc gotx
 COPY vv+1,t0_,2
 lda ek
 sta t2_
 lda ss+1
 sta t3_
 lda ss+2
 cmp #64
 bcs @ok
 cmp #2
 bcs :+
 lda #2            ; almost in line with the wall
: ldy vv
 sty t4_
 ldy ss
 sty t5_
@l: asl t5_
 rol t3_
 rol
 asl t4_
 rol t0_
 rol t1_
 inc t2_
 cmp #64
 bcc @l
@ok: asl
 asl
 sta t4_
 lda t3_
 asl
 rol
 rol
 and #3
 ora t4_
 tax
 lda R2,x
 sta t5_
 sta $5205
 lda t0_
 sta $5206
 lda $5206
 clc
 adc t0_
 sta t0_
 lda t1_
 sta $5206
 adc #0
 sta t4_
 lda $5205
 clc
 adc t0_
 sta t0_
 lda $5206
 adc t4_
 asl t0_
 rol
 asl t0_
 rol
 clc
 adc tcb
 sta tcol
 lda t5_
 sta ts
 lda #1
 sta ts+1
 ldy t2_
 cpy #7
 beq @s
 bcs @u
: lsr ts+1
 ror ts
 iny
 cpy #7
 bne :-
 beq @s
@u: asl ts
 rol ts+1
 dey
 cpy #7
 bne @u
@s: ldy ts+1
 cpy #64
 bcc :+
 ldy #63
: lda (ltp),y
 sta tlight
 lda ts+1          ; rb = half a step - 64 steps
 lsr
 sta t1_
 lda ts
 ror
 sta t0_
 lda t1_
 lsr
 lda t0_
 ror
 sta t2_
 lda ts
 ror
 ror
 ror
 and #$c0
 sta t3_
 lda t0_
 sec
 sbc t3_
 sta rb
 lda t1_
 sbc t2_
 sta rb+1
 rts
.code
