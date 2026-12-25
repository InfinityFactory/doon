; NDooM - what the monsters do: they sleep, see or hear the player, walk after them among the real lines, shoot, throw fire. With the rules and the times of DOOM.
; In a bank of its own at $A000, in place of the map tables; run by main.s after the player, once for each image, for the tics gone by (no more than MOST).
; Pain and death belong to life.s, run by the interrupt: a monster with a picture from there is left alone. Where things are kept: thing.inc
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
MOST=32            ; tics at most for an image: on a real console, with images of 60 or more, monsters go at half speed
WIDE=17            ; half of the side of a monster (20 in DOOM: the squares of the map hold the lines up to 17 units away)
; ---- names on the page zero of the view, which is made after this
p4x=bxp            ; the player, in quarters of a unit
p4y=bxp+2
sj=bxp+4
sn=bxp+5
thr=bxp+6
px4=bxp+7          ; bullets left, or the barrel
dz_=bxp+8          ; how much higher or lower the player is
nd_=bxp+10
ntic=vv              ; tics to go through
mi=vv+1            ; monster
lf=vv+2            ; tics left for it
adx=vv+3           ; how far the player is
ady=vv+5
md=vv+7
dx_=vv+9
dy_=vv+11
mxu=vv+13          ; the monster, in units
myu=vv+15
kd=vv+17
nxq=vv+18          ; where it would like to be, in quarters
nyq=vv+20
qz=vv+22           ; zone and sector there
qs_=vv+23
mfl=vv+24          ; highest floor under it, lowest ceiling, lowest floor
mce=vv+26
mlw=vv+28
mbl=vv+30
mdr=vv+31          ; a door touched, or 255
oldd=vv+32
trn=vv+33
d1_=vv+34
d2_=vv+35
spd_=vv+36         ; units a tic of what is thrown
wz=vv+37
sz_=vv+39          ; minus: it goes down
rx0=vv+40          ; a ray: from, to, up to four heights at its end
ry0=vv+42
rx1=vv+44
ry1=vv+46
rz0=vv+48
rz1=vv+50
ral=vv+58          ; which of them still go through
rmd=vv+59          ; 1: the whole ray, to know where it stops
rmin=et            ; where: 0-255, 255 = it does not
rxl=et+1           ; its box
rxh=et+3
ryl=et+5
ryh=et+7
rsx=et+9
rsy=et+12
ddx=et+15
ddy=et+18
rn_=et+21
lcl=et+22
lpp=et+24
lnp=et+26
L_=et+28
ea=et+40
eb_=et+44
rt=et+48
rgx=et+49
rgy=et+51
ob=et+53
ot=et+55
zmi=et+57
zma=et+59
tm_=et+61
eax=et+67
eay=et+69
ebx=et+71
eby=et+73
np_=et+75          ; which of the new shots, and its kind
kk_=et+76
.assert vv+60<=eye&&et+77<=sinm,error
SNDS=$8000         ; for the noise: a byte for each sector, in the bank of the things, which makes that place again at every image
.macro ASR16 va
 lda va+1
 cmp #$80
 ror va+1
 ror va
.endmacro
.macro NEG16 va
 sec
 lda #0
 sbc va
 sta va
 lda #0
 sbc va+1
 sta va+1
.endmacro
.macro SUBK va,vk,vc   ; c = a - number
 lda va
 sec
 sbc #<(vk)
 sta vc
 lda va+1
 sbc #>(vk)
 sta vc+1
.endmacro
.macro MIND0 vb
 lda #vb
 sta b8
 sta $5114
.endmacro
.pushseg
.segment "MIND"
.include "mind.inc"
; ---- a new level
minit: MIND0 THRAM
 lda #THTB
 sta $5116
 ldx #MSZ
 lda #0
: sta MB-1,x
 dex
 bne :-
 ldx #NW-1
: lda TXL+NPICK,x
 sta wxl,x
 lda TXH+NPICK,x
 sta wxh,x
 lda TYL+NPICK,x
 sta wyl,x
 lda TYH+NPICK,x
 sta wyh,x
 lda #4
 sec
 sbc TAN+NPICK,x
 and #7
 sta wfac,x
 lda #8
 sta wdir,x
 sta wrea,x
 lda ksec,x
 sta wsec,x
 lda kzone,x
 sta mz,x
 dex
 bpl :-
 lda #255
 sta pick
 ldx #NB-1
: lda #255
 sta mz+NW,x
 lda #0
 sta ost,x
 dex
 bpl :-
 sta sqn
 sta glown
 lda #255
 sta sp1+10
 lda #$C7
 sta wrn
 rts
; ---- an image
mind: MIND0 THRAM
 bit sp1+10        ; the first image: as if he had always been here
 bpl :+
 jsr keep
 jsr keep
:
 lda #255
 sta pick
 lda took          ; tics: 7 for 12 frames
 sta $5205
 lda #7
 sta $5206
 lda $5205
 ldy $5206
 clc
 adc wrem
 bcc :+
 iny
: ldx #0
@d: cpy #0
 bne :+
 cmp #12
 bcc @e
: sec
 sbc #12
 bcs :+
 dey
: inx
 cpx #MOST
 bne @d
 lda #0
@e: sta wrem
 stx ntic
 MOV16 pxl,p4x
 MOV16 pyl,p4y
 .repeat 2
 asl p4x
 rol p4x+1
 asl p4y
 rol p4y+1
 .endrepeat
 lda wnew          ; a shot was fired
 beq :+
 lda #0
 sta wnew
 jsr hearing
: ldx #NW-1
@m: stx mi
 jsr one_mind
 ldx mi
 dex
 bpl @m
 ldx #NB-1
: stx mi
 lda ost,x
 beq @n
 jsr fly
 ldx mi
@n: dex
 bpl :-
 jsr salvo
 ldx #NB-1         ; plasma and BFG shine: the third palette has their colour as long as they are there
 lda #0
@g: ldy ost,x
 beq :+
 ldy okd,x
 cmp oglow,y
 bcs :+
 lda oglow,y
: dex
 bpl @g
 sta glown
keep: ldx #NSP-1    ; ---- where the player is in this image, and where he was in the last one
: lda sp1,x
 sta sp2,x
 dex
 bpl :-
 ldx #1
: lda pxl,x
 sta sp1,x
 lda pyl,x
 sta sp1+2,x
 lda floorz,x
 sta sp1+4,x
 dex
 bpl :-
 ldx #3
: lda sinm,x
 sta sp1+6,x
 dex
 bpl :-
 lda angl          ; which eighth: (angle + 64) / 128
 clc
 adc #64
 sta sn
 lda angh
 adc #0
 asl sn
 rol
 and #7
 sta sp1+10
 rts
; ---- kinds of what flies: ball of fire, rocket, plasma, BFG, the light of the BFG. Pictures as NFLY of things.py
oglow: .byte 0,0,1,2,2
ospd: .byte 10,20,25,25
obase: .byte 0,5,9,16
oalt: .byte 1,0,1,1    ; one more picture in flight
obur: .byte 2,6,11,18,24 ; as it bursts: first and last picture, tics in all and for each
olast: .byte 4,8,15,23,27
odur: .byte 18,18,20,48,32
oper: .byte 6,6,4,8,8
osnd: .byte SFX_BURN,SFX_BANG,SFX_BURN,SFX_BFGEND
; ---- what the weapon has thrown since the last image
salvo: lda #GUNRAM
 sta b3
 sta $5113
 ldy #0
@q: lda qr
 cmp qw
 beq @e
 and #3
 tax
 lda qk,x
 sta sqk,y
 lda qm,x
 sta sqm,y
 lda qt,x
 sta sqt,y
 lda gclk
 sec
 sbc qa,x
 sta sqa,y
 inc qr
 iny
 cpy #NQ
 bne @q
@e: sty sqn
 lda #1
 sta b3
 sta $5113
 lda #0
 sta np_
@s: ldx np_
 cpx sqn
 bcs @o
 jsr freeb
 bcc :+
@o: rts
: sty sj
 ldy sqk,x
 sty kk_
 lda ospd,y
 sta spd_
 lda sqt,x         ; at whom, or straight on
 cmp #255
 beq @straight
 sec
 sbc #NPICK
 tax
 jsr there
 SUB16 mxu,sp2,dx_
 SUB16 myu,sp2+2,dy_
 jsr far
 SUB16 wz,sp2+4,tm_ ; its middle, from 32 over the floor
 SUBK tm_,4,dz_
 lda dz_+1
 sta sz_
 bpl :+
 NEG16 dz_
: jsr @from
 jsr aimv
 jmp @fly
@straight: jsr @from
 lda sp2+8
 ldx sp2+9
 jsr part_of
 sta ovxl,y
 txa
 sta ovxh,y
 lda sp2+6
 ldx sp2+7
 jsr part_of
 sta ovyl,y
 txa
 sta ovyh,y
 lda #0
 sta ovzl,y
 sta ovzh,y
@fly: ldx np_
 lda sqm,x
 sta omu,y
 lda sp2+10
 sta ofac,y
 lda ntic
 pha
 lda sqa,x         ; it has flown since then
 cmp #4            ; not in his eyes
 bcs :+
 lda #4
: cmp #MOST
 bcc :+
 lda #MOST
: sta ntic
 sty mi
 ldx mi
 lda ost,x
 jsr fly
 pla
 sta ntic
 inc np_
 jmp @s
@from: MOV16 sp2,mxu
 MOV16 sp2+2,myu
 MOV16 sp2+4,wz
 lda kk_
 jmp place
part_of: sta $5205  ; A = sine, X its sign -> X and A = spd_ * it; Y = sj
 lda spd_
 sta $5206
 MOV16 $5205,tm_
 txa
 bpl :+
 NEG16 tm_
: ldx tm_+1
 lda tm_
 ldy sj
 rts
freeb: ldy #NB-1   ; a free place for a shot: Y, or carry set
: lda ost,y
 beq :+
 dey
 cpy #NBI
 bcs :-
 sec
 rts
: clc
 rts
place: ldy sj      ; something of kind A begins to fly from mxu, myu, 32 over wz
 sta okd,y
 tax
 lda obase,x
 sta opc,y
 lda mxu
 sta oxl,y
 lda mxu+1
 sta oxh,y
 lda myu
 sta oyl,y
 lda myu+1
 sta oyh,y
 lda wz
 clc
 adc #32
 sta ozl,y
 lda wz+1
 adc #0
 sta ozh,y
 lda #128
 sta oxf,y
 sta oyf,y
 sta ozf,y
 lda #1
 sta ost,y
 rts
; place and height of thing X of those that can be hit; NM is the player
there: cpx #NW
 bcs :+
 jmp here
: cpx #NM
 beq @p
 lda #THTB
 sta $5116
 lda TXL+NPICK,x
 sta mxu
 lda TXH+NPICK,x
 sta mxu+1
 lda TYL+NPICK,x
 sta myu
 lda TYH+NPICK,x
 sta myu+1
 .repeat 2
 ASR16 mxu
 ASR16 myu
 .endrepeat
 ldy PSC+NPICK,x
 lda secfl,y
 sta wz
 lda secfh,y
 sta wz+1
 rts
@p: MOV16 pxl,mxu
 MOV16 pyl,myu
 MOV16 floorz,wz
 rts
harm: pha          ; thing X loses A points: life.s takes them away, at the next tic
 lda #GUNRAM
 sta b3
 sta $5113
: lda lhit,x
 bne :-
 pla
 sta lhit,x
 lda #1
 sta b3
 sta $5113
 rts
one_mind: ldy kkind,x
 sty kd
 jsr here
 ldx mi
 lda gone+NPICK,x
 beq @alive
 ldy mdrop,x       ; ---- dead: what it left may be taken
 bmi @o
 lda gone,y
 bne @o
 lda adx+1
 ora ady+1
 bne @o
 lda #35
 cmp adx
 bcc @o
 cmp ady
 bcc @o
 lda dz_+1
 bne @o
 lda dz_
 cmp #TALL
 bcs @o
 sty pick
@o: rts
@alive: jsr sees
 ldx mi
 lda whp,x         ; hurt: awake, and angry
 ldy kd
 cmp kfull,y
 beq :+
 lda wmod,x
 bne :+
 lda #0
 sta wrea,x
 lda #1
 sta wtim,x
 jsr wake
: ldx mi
 lda tfrd,x        ; in pain: life.s has it
 beq :+
 lda #1
 sta wmod,x
 sta wtim,x
 lda wfl,x
 and #$F7
 ora #2
 sta wfl,x
 lda #0
 sta wrea,x
 rts
: lda wmod,x
 bne @awake
 lda health
 beq @o
 lda wfl,x         ; ---- asleep. Heard something?
 and #4
 beq @look
 lda kdeaf,x
 beq @wake
 lda wsee,x        ; the deaf ones look around for it
 bne @wake
@look: lda wsee,x
 beq @o
 lda adx           ; seen: in front, or very near
 cmp #64
 lda adx+1
 sbc #0
 bcs @front
 lda ady
 cmp #64
 lda ady+1
 sbc #0
 bcc @wake
@front: jsr ahead
 bmi @o
@wake: ldx mi
 lda #1
 sta wtim,x
 jsr wake
@awake: lda health  ; ---- awake
 bne *+5
 jmp @still
 lda ntic
 bne *+5
 jmp @pic
 sta lf
@run: ldx mi
 lda lf
 cmp wtim,x
 bcs :+
 lda wtim,x
 sec
 sbc lf
 sta wtim,x
 jmp @pic
: sec
 sbc wtim,x
 sta lf
 lda wmod,x
 cmp #2
 beq @fire
 cmp #3
 beq @after
@walk: lda #1      ; a step
 sta wmod,x
 jsr chase
 ldx mi
 ldy kd
 lda wmod,x
 cmp #2
 bne :+
 lda kaim,y
 bne @t
: lda kstep,y
@t: sta wtim,x
@go: jmp @run
@fire: lda #3
 sta wmod,x
 ldy kd
 lda kshot,y
 sta wtim,x
 jsr attack
 jmp @run
@after: lda wfl,x  ; the zombies lower the weapon first
 eor #8
 sta wfl,x
 and #8
 beq @walk
 ldy kd
 lda klow,y
 beq @walk0
 sta wtim,x
 bne @go
@walk0: lda wfl,x
 and #$F7
 sta wfl,x
 jmp @walk
@still: lda #1
 sta wmod,x
@pic: ldx mi       ; ---- its picture
 ldy kd
 lda wmod,x
 cmp #2
 beq @a
 bcs @s
 lda wstp,x
 lsr
 and #3
 jmp @f
@a: lda kaim2,y    ; the imp raises its arm in two times
 cmp wtim,x
 lda #4
 bcc @f
 lda kaim2,y
 beq :+
 lda #5
 bne @f
: lda #4
 bne @f
@s: lda wfl,x
 and #8
 beq :+
 lda #4
 bne @f
: lda kfire,y
@f: clc
 adc kbase,y
 sta tfrd,x
 rts
kstep: .byte 4,3,3
kaim: .byte 10,10,16
kaim2: .byte 0,0,8
kshot: .byte 8,10,6
klow: .byte 8,10,0
kfire: .byte 5,5,6
wake: lda #1       ; X
 sta wmod,x
 ldy kd
 cpy #2
 beq @i
 jsr mrand
 and #1
 clc
 adc #SFX_SIGHT1
 bne :+
@i: lda #SFX_SIGHTI
: sta sfxq
 rts
; monster X: where it is, and the player from there
here: lda wxl,x
 sta mxu
 lda wxh,x
 sta mxu+1
 lda wyl,x
 sta myu
 lda wyh,x
 sta myu+1
 .repeat 2
 ASR16 mxu
 ASR16 myu
 .endrepeat
 ldy wsec,x
 lda secfl,y
 clc
 adc wdz,x
 sta wz
 lda secfh,y
 adc #0
 sta wz+1
 SUB16 floorz,wz,dz_
 lda dz_+1
 bpl :+
 NEG16 dz_
: SUB16 pxl,mxu,dx_
 SUB16 pyl,myu,dy_
far: MOV16 dx_,adx
 lda dx_+1
 bpl :+
 NEG16 adx
: MOV16 dy_,ady
 lda dy_+1
 bpl :+
 NEG16 ady
: lda adx          ; the larger, and half of the other one
 cmp ady
 lda adx+1
 sbc ady+1
 bcc :+
 lda ady+1
 lsr
 sta md+1
 lda ady
 ror
 clc
 adc adx
 sta md
 lda md+1
 adc adx+1
 sta md+1
 rts
: lda adx+1
 lsr
 sta md+1
 lda adx
 ror
 clc
 adc ady
 sta md
 lda md+1
 adc ady+1
 sta md+1
 rts
; the way to the player against where it looks: negative when it is behind
ahead: ldy wfac,x
 lda #0
 sta tm_
 sta tm_+1
 lda dirx,y
 beq @y
 bmi :+
 MOV16 dx_,tm_
 jmp @y
: SUB16 tm_,dx_,tm_
@y: lda diry,y
 beq @o
 bmi :+
 ADD16 tm_,dy_
 jmp @o
: SUB16 tm_,dy_,tm_
@o: lda tm_+1
 rts
dirx: .byte 1,1,0,<-1,<-1,<-1,0,1
diry: .byte 0,1,1,1,0,<-1,<-1,<-1
; can monster X see the player? First what is known of its zone, then the lines
sees: lda #0
 sta wsee,x
 lda health
 beq @o
 lda mz,x
 lsr
 lsr
 lsr
 tay
 lda mz,x
 and #7
 tax
 lda mbit,x
 and pv+32,y
 beq @o
 jsr sight
 bcs @o
 ldx mi
 lda #1
 sta wsee,x
@o: rts
sight: jsr eyes_    ; does the player see what is at mxu, myu, wz? carry clear: yes
 MOV16 pxl,rx1
 MOV16 pyl,ry1
 ldx #0
 ldy #0
: lda floorz
 clc
 adc khigh,y
 sta rz1,x
 lda floorz+1
 adc #0
 sta rz1+1,x
 inx
 inx
 iny
 cpy #4
 bne :-
 lda #15
 sta ral
 jmp ray
eyes_: MOV16 mxu,rx0 ; a ray from its eyes
 MOV16 myu,ry0
 lda wz
 clc
 adc #42
 sta rz0
 lda wz+1
 adc #0
 sta rz0+1
 lda #0
 sta rmd
 rts
khigh: .byte 4,20,38,54
mbit: .byte 1,2,4,8,16,32,64,128
; ---- a step after the player: A_Chase
chase: lda wrea,x
 beq :+
 dec wrea,x
: lda wdir,x       ; it turns by an eighth
 cmp #8
 bcs @t
 sec
 sbc wfac,x
 and #7
 beq @t
 cmp #4
 bcs :+
 lda wfac,x
 adc #1
 bne :++
: lda wfac,x
 clc
 adc #7
: and #7
 sta wfac,x
@t: inc wstp,x
 lda wfl,x         ; it has just attacked: another way
 lsr
 bcc :+
 lda wfl,x
 and #$FE
 sta wfl,x
 jmp newdir
: lda wsee,x
 beq @no
 lda kd
 cmp #2
 bne :+
 lda md
 cmp #60
 lda md+1
 sbc #0
 bcc @hit
: lda wcnt,x
 bne @no
 lda wfl,x         ; hurt: it answers at once
 and #2
 bne @yes
 lda wrea,x
 bne @no
 jsr chance
 bcs @no
@yes: ldx mi
 lda wfl,x
 and #$FD
 ora #1
 sta wfl,x
@hit: ldx mi
 lda #2
 sta wmod,x
 jmp face
@no: ldx mi
 dec wcnt,x
 bmi newdir
 jsr move
 bcs newdir
 rts
; does it shoot from this far? carry clear: yes
chance: SUBK md,64,tm_
 lda kd
 cmp #2
 beq :+
 SUBK tm_,128,tm_
: lda tm_+1
 bmi @y
 bne :+
 lda tm_
 cmp #200
 bcc :++
: lda #200
: sta tm_
 jsr mrand
 cmp tm_
 bcc @n
@y: clc
 rts
@n: sec
 rts
; ---- P_NewChaseDir
newdir: ldx mi
 lda wdir,x
 sta oldd
 ldy #8
 cmp #8
 bcs :+
 eor #4
 tay
: sty trn
 lda #8
 sta d1_
 sta d2_
 lda adx+1
 bne :+
 lda adx
 cmp #11
 bcc @y
: lda #0
 bit dx_+1
 bpl :+
 lda #4
: sta d1_
@y: lda ady+1
 bne :+
 lda ady
 cmp #11
 bcc @diag
: lda #2
 bit dy_+1
 bpl :+
 lda #6
: sta d2_
@diag: lda d1_
 cmp #8
 beq @one
 lda d2_
 cmp #8
 beq @one
 cmp #2            ; north east 1, north west 3, south west 5, south east 7
 bne :+
 lda d1_
 lsr
 clc
 adc #1
 bne :++
: lda d1_
 lsr
 eor #2
 clc
 adc #5
: cmp trn
 beq @one
 jsr trywalk
 bcs @one
 rts
@one: jsr mrand
 cmp #201
 bcs @swap
 lda adx
 cmp ady
 lda adx+1
 sbc ady+1
 bcs :+
@swap: lda d1_
 ldy d2_
 sta d2_
 sty d1_
: lda d1_
 jsr @some
 lda d2_
 jsr @some
 lda oldd
 cmp #8
 bcs :+
 jsr trywalk
 bcc @r
: jsr mrand        ; any other, from one end or the other
 lsr
 lda #0
 ldy #1
 bcc :+
 lda #7
 ldy #255
: sta d1_
 sty d2_
@a: lda d1_
 cmp trn
 beq :+
 jsr trywalk
 bcc @r
: lda d1_
 clc
 adc d2_
 sta d1_
 cmp #8
 bcc @a
 lda trn
 cmp #8
 bcs :+
 jsr trywalk
 bcc @r
: ldx mi
 lda #8
 sta wdir,x
@r: rts
@some: cmp #8
 bcs @r
 cmp trn
 beq @r
 jsr trywalk
 bcs @r
 pla               ; done: back to who asked for the direction
 pla
 rts
trywalk: ldx mi
 sta wdir,x
 jsr move
 bcs :+
 jsr mrand
 and #15
 ldx mi
 sta wcnt,x
 clc
: rts
; ---- 8 units along its direction; carry set: it cannot. A door in the way opens
move: ldx mi
 ldy wdir,x
 cpy #8
 bcs @no
 lda wxl,x
 clc
 adc sxl,y
 sta nxq
 lda wxh,x
 adc sxh,y
 sta nxq+1
 lda wyl,x
 clc
 adc syl,y
 sta nyq
 lda wyh,x
 adc syh,y
 sta nyq+1
 jsr mtry
 bcs @door
 ldx mi
 lda nxq
 sta wxl,x
 lda nxq+1
 sta wxh,x
 lda nyq
 sta wyl,x
 lda nyq+1
 sta wyh,x
 lda qz
 sta mz,x
 ldy qs_
 tya
 sta wsec,x
 lda mfl
 sec
 sbc secfl,y
 sta wdz,x
 jsr here
 clc
 rts
@door: ldy mdr
 bmi @no
 ldx mi
 lda mst,y
 beq :+
 cmp #3
 bne :++
: lda #1
 sta mst,y
: lda #8
 sta wdir,x
 clc
 rts
@no: sec
 rts
.define QX 32,23,0,-23,-32,-23,0,23
.define QY 0,23,32,23,0,-23,-32,-23
sxl: .lobytes QX
sxh: .hibytes QX
syl: .lobytes QY
syh: .hibytes QY
; ---- can the monster be at nxq,nyq? carry clear: yes. Then qz,qs_ zone and sector, mfl the floor
mtry: lda #255
 sta mdr
 MOV16 nxq,qx
 MOV16 nyq,qy
 .repeat 2
 ASR16 qx
 ASR16 qy
 .endrepeat
 jsr crowd
 bcc :+
 rts
: jsr locate
 ldy qs_
 lda secfl,y
 sta mfl
 sta mlw
 lda secfh,y
 sta mfl+1
 sta mlw+1
 lda seccl,y
 sta mce
 lda secch,y
 sta mce+1
 lda #0
 sta mbl
 sta lcl+1
 SUBK qx,WIDE-1,rxl ; lines that only touch the side do not count
 SUBK qy,WIDE-1,ryl
 lda qx
 clc
 adc #WIDE-1
 sta rxh
 lda qx+1
 adc #0
 sta rxh+1
 lda qy
 clc
 adc #WIDE-1
 sta ryh
 lda qy+1
 adc #0
 sta ryh+1
 jsr mcell
@l: jsr nextl
 beq @end
 jsr away
 bcs @l
 jsr corners
 bcs @l
 lda L_+11
 beq @w
 cmp #$7F
 beq @w
 cmp #$40
 bcc @w
 cmp #$80
 bcs @w
 and #$3F
 sta mdr
@w: bit L_+8
 bmi @b
 bvc @two
@b: lda #1
 sta mbl
 bne @l
@two: ldy L_+9
 jsr narrower
 ldy L_+10
 jsr narrower
 jmp @l
@end: MIND0 THRAM
 lda mbl
 bne no_
 SUB16 mce,mfl,tm_
 jsr room
 bcs no_
 SUB16 mce,wz,tm_
 jsr room
 bcs no_
 SUB16 mfl,wz,tm_  ; no step above 24
 jsr step24
 bcs no_
 SUB16 mfl,mlw,tm_ ; and none down
step24: lda tm_+1
 bmi @y
 bne @no
 lda tm_
 cmp #25
 rts
@y: clc
 rts
@no:
no_: sec
 rts
room: lda tm_+1
 bmi @no
 bne @y
 lda tm_
 cmp #TALL
 bcc @no
@y: clc
 rts
@no: sec
 rts
narrower: lda mfl
 cmp secfl,y
 lda mfl+1
 sbc secfh,y
 bvc :+
 eor #$80
: bpl :+
 lda secfl,y
 sta mfl
 lda secfh,y
 sta mfl+1
: lda secfl,y
 cmp mlw
 lda secfh,y
 sbc mlw+1
 bvc :+
 eor #$80
: bpl :+
 lda secfl,y
 sta mlw
 lda secfh,y
 sta mlw+1
: lda seccl,y
 cmp mce
 lda secch,y
 sbc mce+1
 bvc :+
 eor #$80
: bpl :+
 lda seccl,y
 sta mce
 lda secch,y
 sta mce+1
: rts
; does line L_ go through the box? For the slanting ones: are its corners on both sides? carry clear: yes
corners: lda L_+8
 and #3
 bne :+
 clc
 rts
: jsr ends
 lda L_+8
 lsr
 bcc @down
 SUB16 ryh,eay,k1
 SUB16 rxl,eax,k2
 jsr cross_
 sta sn
 SUB16 ryl,eay,k1
 SUB16 rxh,eax,k2
 jmp @two
@down: SUB16 ryl,eay,k1
 SUB16 rxl,eax,k2
 jsr cross_
 sta sn
 SUB16 ryh,eay,k1
 SUB16 rxh,eax,k2
@two: jsr cross_
 eor sn
 asl
 bcs :+
 sec
 rts
: clc
 rts
; ends of line L_, and how it goes
ends: MOV16 L_,eax
 MOV16 L_+2,ebx
 lda L_+8
 and #2
 bne :+
 MOV16 L_+4,eay
 MOV16 L_+6,eby
 jmp :++
: MOV16 L_+6,eay
 MOV16 L_+4,eby
: SUB16 ebx,eax,ldx_
 SUB16 eby,eay,ldy_
 rts
; is a thing in the way? The player, monsters, barrels, columns: but one that is already on it lets it go. carry set: yes
crowd: MOV16 p4x,k1
 MOV16 p4y,k2
 lda #144
 jsr near4
 bcs @no
 ldy #NW-1
@m: cpy mi
 beq @n
 lda gone+NPICK,y
 bne @n
 lda wxl,y
 sta k1
 lda wxh,y
 sta k1+1
 lda wyl,y
 sta k2
 lda wyh,y
 sta k2+1
 lda #160
 jsr near4
 bcs @no
@n: dey
 bpl @m
 lda #THTB
 sta $5116
 ldy #NTH-1
@t: lda gone,y
 bne @u
 lda TXL,y
 sta k1
 lda TXH,y
 sta k1+1
 lda TYL,y
 sta k2
 lda TYH,y
 sta k2+1
 lda #120
 cpy #NSHOOT
 bcc :+
 lda #144
: jsr near4
 bcs @no
@u: dey
 cpy #NPICK+NW
 bcs @t
 clc
@no: rts
near4: sta thr     ; keeps Y
 sty sj
 lda k1
 sec
 sbc nxq
 tax
 lda k1+1
 sbc nxq+1
 jsr under
 bcs @far
 lda k2
 sec
 sbc nyq
 tax
 lda k2+1
 sbc nyq+1
 jsr under
 bcs @far
 ldy mi            ; it touches: and before?
 lda k1
 sec
 sbc wxl,y
 tax
 lda k1+1
 sbc wxh,y
 jsr under
 bcs @yes
 lda k2
 sec
 sbc wyl,y
 tax
 lda k2+1
 sbc wyh,y
 jsr under
 bcs @yes
@far: ldy sj
 clc
 rts
@yes: ldy sj
 rts
under: beq :+      ; X and A = a distance: carry clear when less than thr
 cmp #$FF
 bne @far
 txa
 eor #$FF
 cmp thr
 rts
: cpx thr
 rts
@far: sec
 rts
; ---- zone and sector of qx,qy
locate: lda #NODB
 sta $5116
 ldx #235
@n: jsr mside
 lsr
 lda NK,x
 bcs @left
 pha
 lda NR,x
 tax
 pla
 bpl @n
 bmi @leaf
@left: pha
 lda NL,x
 tax
 pla
 asl
 bpl @n
@leaf: stx qz
 lda SSEC,x
 sta qs_
 rts
mside: lda NK,x    ; as sideq of moves.s
 and #7
 cmp #4
 beq @slant
 cmp #2
 bcs @vert
 sta t0_
 lda NY,x
 cmp qy
 lda NY+256,x
 sbc qy+1
 bvc :+
 eor #$80
: asl
 lda #0
 rol
 eor t0_
 rts
@vert: and #1
 sta t0_
 lda NX,x
 cmp qx
 lda NX+256,x
 sbc qx+1
 bvc :+
 eor #$80
: asl
 lda #0
 rol
 eor #1
 eor t0_
 rts
@slant: stx nd_
 lda NDX,x
 sta ldx_
 lda NDX+256,x
 sta ldx_+1
 lda NDY,x
 sta ldy_
 lda NDY+256,x
 sta ldy_+1
 lda qy
 sec
 sbc NY,x
 sta k1
 lda qy+1
 sbc NY+256,x
 sta k1+1
 lda qx
 sec
 sbc NX,x
 sta k2
 lda qx+1
 sbc NX+256,x
 sta k2+1
 jsr cross_
 asl
 lda #0
 rol
 eor #1
 ldx nd_
 rts
; ---- lines of the square of the map around qx,qy: lpp; carry set when it is the same as before (lcl)
mcell: MIND0 BLKB
 lda #LINB
 sta $5116
 lda qy
 asl
 lda qy+1
 rol
 clc
 adc #38
 sta $5205
 lda #CELLSX
 sta $5206
 lda qx
 asl
 lda qx+1
 rol
 clc
 adc #6
 clc
 adc $5205
 sta p1_
 lda $5206
 adc #>blk
 sta p1_+1
 cmp lcl+1
 bne :+
 lda p1_
 cmp lcl
 beq @same
: MOV16 p1_,lcl
 ldy #0
 lda (p1_),y
 sta lpp
 lda p1_
 clc
 adc #<CELLS
 sta p1_
 lda p1_+1
 adc #>CELLS
 sta p1_+1
 lda (p1_),y
 sta lpp+1
 clc
@same: rts
nextl: ldy #1      ; next line -> lnp; zero flag: no more
 lda (lpp),y
 beq @o
 sta lnp+1
 dey
 lda (lpp),y
 sta lnp
 lda lpp
 clc
 adc #2
 sta lpp
 bcc :+
 inc lpp+1
: lda #1
@o: rts
away: ldy #2       ; line lnp against the box: carry set when it is outside; if not, it is in L_
 lda (lnp),y
 cmp rxl
 iny
 lda (lnp),y
 sbc rxl+1
 bvc :+
 eor #$80
: bmi @out
 ldy #0
 lda rxh
 cmp (lnp),y
 iny
 lda rxh+1
 sbc (lnp),y
 bvc :+
 eor #$80
: bmi @out
 ldy #6
 lda (lnp),y
 cmp ryl
 iny
 lda (lnp),y
 sbc ryl+1
 bvc :+
 eor #$80
: bmi @out
 ldy #4
 lda ryh
 cmp (lnp),y
 iny
 lda ryh+1
 sbc (lnp),y
 bvc :+
 eor #$80
: bmi @out
 ldy #11
: lda (lnp),y
 sta L_,y
 dey
 bpl :-
 clc
 rts
@out: sec
 rts
; ---- does something stop the ray from rx0,ry0,rz0 to rx1,ry1 and the heights rz1? carry set: yes. With rmd it goes on, and rmin is where
ray: lda #255
 sta rmin
 lda #0
 sta lcl+1
 SUB16 rx1,rx0,rgx
 SUB16 ry1,ry0,rgy
 MOV16 rgx,k1
 lda rgx+1
 bpl :+
 NEG16 k1
 MOV16 rx1,rxl
 MOV16 rx0,rxh
 jmp @y
: MOV16 rx0,rxl
 MOV16 rx1,rxh
@y: MOV16 rgy,k2
 lda rgy+1
 bpl :+
 NEG16 k2
 MOV16 ry1,ryl
 MOV16 ry0,ryh
 jmp @z
: MOV16 ry0,ryl
 MOV16 ry1,ryh
@z: MOV16 rz0,zmi   ; heights it goes through
 MOV16 rz0,zma
 ldx #0
 lda ral
 sta tm_
@h: lsr tm_
 bcc @h2
 lda rz1,x
 cmp zmi
 lda rz1+1,x
 sbc zmi+1
 bvc :+
 eor #$80
: bpl :+
 lda rz1,x
 sta zmi
 lda rz1+1,x
 sta zmi+1
: lda zma
 cmp rz1,x
 lda zma+1
 sbc rz1+1,x
 bvc :+
 eor #$80
: bpl @h2
 lda rz1,x
 sta zma
 lda rz1+1,x
 sta zma+1
@h2: inx
 inx
 lda tm_
 bne @h
 lda k1            ; points along it, no more than 34 units apart: the square of each has the lines of 17 more on each side
 cmp k2
 lda k1+1
 sbc k2+1
 bcs :+
 MOV16 k2,k1
: lda #0
 sta ddx
 sta ddy
 MOV16 rgx,ddx+1
 MOV16 rgy,ddy+1
 lda #1
 sta rn_
@s: lda k1+1
 bne :+
 lda k1
 cmp #34
 bcc @go
: lsr k1+1
 ror k1
 asl rn_
 lda ddx+2
 cmp #$80
 ror ddx+2
 ror ddx+1
 ror ddx
 lda ddy+2
 cmp #$80
 ror ddy+2
 ror ddy+1
 ror ddy
 jmp @s
@go: lda #0
 sta rsx
 sta rsy
 MOV16 rx0,rsx+1
 MOV16 ry0,rsy+1
@p: MOV16 rsx+1,qx
 MOV16 rsy+1,qy
 jsr mcell
 bcs @next
@l: jsr nextl
 beq @next
 jsr away
 bcs @l
 jsr meets
 bcs @l
 jsr stops
 bcc @l
 lda rmd
 beq @no
 bne @l
@next: lda rn_
 beq @end
 dec rn_
 clc
 lda rsx
 adc ddx
 sta rsx
 lda rsx+1
 adc ddx+1
 sta rsx+1
 lda rsx+2
 adc ddx+2
 sta rsx+2
 clc
 lda rsy
 adc ddy
 sta rsy
 lda rsy+1
 adc ddy+1
 sta rsy+1
 lda rsy+2
 adc ddy+2
 sta rsy+2
 jmp @p
@end: MIND0 THRAM
 clc
 rts
@no: MIND0 THRAM
 sec
 rts
; does the ray cross line L_? carry clear: yes, ea and eb_ = how far its ends are from the line
meets: jsr ends
 lda L_+8
 and #3
 bne @slant
 lda ldx_
 ora ldx_+1
 bne @flat
 SUB16 rx0,eax,ea
 SUB16 rx1,eax,eb_
 jmp @wide
@flat: SUB16 ry0,eay,ea
 SUB16 ry1,eay,eb_
@wide: ldx #0
 lda ea+1
 bpl :+
 dex
: stx ea+2
 stx ea+3
 ldx #0
 lda eb_+1
 bpl :+
 dex
: stx eb_+2
 stx eb_+3
 jmp @sides
@slant: SUB16 ry0,eay,k1
 SUB16 rx0,eax,k2
 jsr cross_
 COPY mq,ea,4
 SUB16 ry1,eay,k1
 SUB16 rx1,eax,k2
 jsr cross_
 COPY mq,eb_,4
@sides: lda ea+3
 eor eb_+3
 bpl @no
 MOV16 rgx,ldx_
 MOV16 rgy,ldy_
 SUB16 eay,ry0,k1
 SUB16 eax,rx0,k2
 jsr cross_
 sta sn
 SUB16 eby,ry0,k1
 SUB16 ebx,rx0,k2
 jsr cross_
 eor sn
 bpl @no
 clc
 rts
@no: sec
 rts
; is it stopped there? carry set: nothing goes through
stops: ldy L_+10
 cpy #255
 bne :+
@wall: lda rmd
 bne :++
 sec
 rts
: jmp @open
: jsr part_
@near: lda rt
 cmp rmin
 bcs :+
 sta rmin
: sec
 rts
@open: jsr hole
 LESS ob,ot
 bcc @wall
 LESS zmi,ob
 bcs @check
 LESS ot,zma
 bcs @check
 rts
@check: jsr part_
 ldx #6
 ldy #3
@c: lda ral
 and mbit,y
 bne *+5
 jmp @d
 sty sj
 lda rz1,x         ; its height there
 sec
 sbc rz0
 sta tm_
 lda rz1+1,x
 sbc rz0+1
 sta tm_+1
 bpl :+
 NEG16 tm_
 lda #$80
: and #$80
 sta sn
 lda tm_
 sta $5205
 lda rt
 sta $5206
 lda $5206
 sta tm_+2
 lda #0
 sta tm_+3
 lda tm_+1
 beq :+
 sta $5205
 lda $5205
 clc
 adc tm_+2
 sta tm_+2
 lda $5206
 adc #0
 sta tm_+3
: bit sn
 bpl :+
 NEG16 tm_+2
: ADD16 tm_+2,rz0
 LESS tm_+2,ob
 bcs @out
 LESS ot,tm_+2
 bcc @d0
@out: lda rmd
 beq *+5
 jmp @near
 ldy sj
 lda ral
 eor mbit,y
 sta ral
@d0: ldy sj
@d: dex
 dex
 dey
 bmi *+5
 jmp @c
 lda ral
 bne :+
 sec
 rts
: clc
 rts
hole: ldy L_+9     ; between the two sectors: ob and ot
 ldx L_+10
 lda secfl,y
 sta ob
 lda secfh,y
 sta ob+1
 lda seccl,y
 sta ot
 lda secch,y
 sta ot+1
 lda ob
 cmp secfl,x
 lda ob+1
 sbc secfh,x
 bvc :+
 eor #$80
: bpl :+
 lda secfl,x
 sta ob
 lda secfh,x
 sta ob+1
: lda seccl,x
 cmp ot
 lda secch,x
 sbc ot+1
 bvc :+
 eor #$80
: bpl :+
 lda seccl,x
 sta ot
 lda secch,x
 sta ot+1
: rts
part_: lda ea+3    ; rt = how far along the ray, 0-255
 bpl :+
 ldx #ea
 jsr neg4
 jmp :++
: ldx #eb_
 jsr neg4
: COPY ea,mr,4
 clc
 lda ea
 adc eb_
 sta mq
 lda ea+1
 adc eb_+1
 sta mq+1
 lda ea+2
 adc eb_+2
 sta mq+2
 lda ea+3
 adc eb_+3
 sta mq+3
part2: lda mq+3    ; rt = mr / mq
 beq :+
 COPY mq+1,mq,3
 COPY mr+1,mr,3
 lda #0
 sta mq+3
 sta mr+3
: lda mq+2
 beq :+
 lsr mq+2
 ror mq+1
 ror mq
 lsr mr+2
 ror mr+1
 ror mr
 jmp :-
: ldx #8
@b: asl mr
 rol mr+1
 bcs @sub
 lda mr
 cmp mq
 lda mr+1
 sbc mq+1
 bcc @r
@sub: lda mr
 sbc mq
 sta mr
 lda mr+1
 sbc mq+1
 sta mr+1
 sec
@r: rol rt
 dex
 bne @b
 rts
neg4: sec
 lda #0
 sbc 0,x
 sta 0,x
 lda #0
 sbc 1,x
 sta 1,x
 lda #0
 sbc 2,x
 sta 2,x
 lda #0
 sbc 3,x
 sta 3,x
 rts
; mq = ldx_ * k1 - ldy_ * k2, and its sign in A
cross_: MOV16 ldx_,ma
 MOV16 k1,mb
 jsr mmul
 COPY mr,mq,4
 MOV16 ldy_,ma
 MOV16 k2,mb
 jsr mmul
 sec
 lda mq
 sbc mr
 sta mq
 lda mq+1
 sbc mr+1
 sta mq+1
 lda mq+2
 sbc mr+2
 sta mq+2
 lda mq+3
 sbc mr+3
 sta mq+3
 rts
mmul: lda ma+1     ; mr = ma * mb, signed
 eor mb+1
 php
 lda ma+1
 bpl :+
 NEG16 ma
: lda mb+1
 bpl :+
 NEG16 mb
: lda ma
 sta $5205
 lda mb
 sta $5206
 lda $5205
 sta mr
 lda $5206
 sta mr+1
 lda #0
 sta mr+2
 sta mr+3
 lda mb+1
 beq :+
 sta $5206
 lda $5205
 clc
 adc mr+1
 sta mr+1
 lda $5206
 adc #0
 sta mr+2
: lda ma+1
 beq @s
 sta $5205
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
: lda mb+1
 beq @s
 sta $5206
 lda $5205
 clc
 adc mr+2
 sta mr+2
 lda $5206
 adc mr+3
 sta mr+3
@s: plp
 bpl :+
 ldx #mr
 jmp neg4
: rts
mrand: ldy #8      ; A = random; keeps X
 lda wrn
: asl
 rol wrn+1
 bcc :+
 eor #$2d
: dey
 bne :--
 sta wrn
 rts
mod: sec           ; A mod sn
: sbc sn
 bcs :-
 adc sn
 rts
; ---- it turns to the player
face: lda adx      ; which eighth: across when the smaller side is more than 3/8 of the larger
 cmp ady
 lda adx+1
 sbc ady+1
 bcc @tall
 MOV16 adx,k1
 MOV16 ady,k2
 jsr slim
 bcs @diag
 lda #0
 bit dx_+1
 bpl @s
 lda #4
 bne @s
@tall: MOV16 ady,k1
 MOV16 adx,k2
 jsr slim
 bcs @diag
 lda #2
 bit dy_+1
 bpl @s
 lda #6
 bne @s
@diag: bit dy_+1
 bmi :+
 lda #1
 bit dx_+1
 bpl @s
 lda #3
 bne @s
: lda #7
 bit dx_+1
 bpl @s
 lda #5
@s: ldx mi
 sta wfac,x
 rts
slim: lsr k1+1     ; carry set when k2 >= 3/8 of k1
 ror k1
 lsr k1+1
 ror k1
 MOV16 k1,tm_
 lsr tm_+1
 ror tm_
 ADD16 k1,tm_
 lda k2
 cmp k1
 lda k2+1
 sbc k1+1
 rts
; ---- the shot, the claws, or the fire
attack: jsr face
 lda kd
 cmp #2
 beq imp
 cmp #1
 lda #SFX_PISTOL
 ldy #1
 bcc :+
 lda #SFX_SHOTGUN
 ldy #3
: sta sfxq
 lda wsee,x
 beq @o
@p: sty px4
 jsr mrand         ; it strays as in DOOM: the difference of two random numbers, 0.088 degrees each
 sta sn
 jsr mrand
 sec
 sbc sn
 bcs :+
 eor #$FF
 adc #1
: sta ma
 lda #0
 sta ma+1
 MOV16 md,mb
 jsr mmul
 lda mr+2
 bne @n
 lda mr+1
 cmp #>13000
 bcs @n
 lda #5
 jsr points
@n: ldy px4
 dey
 bne @p
@o: rts
points: sta sn     ; the player loses 3 * (1 to A)
 jsr mrand
 jsr mod
 sta sn
 asl
 adc sn
 adc #3
 ldx health
 beq :+
 jsr wound
: rts
imp: lda wsee,x
 beq @fire
 lda md
 cmp #60
 lda md+1
 sbc #0
 bcs @fire
 lda #SFX_CLAW
 sta sfxq
 lda #8
 jmp points
@fire: ldy #NBI-1
: lda ost,y
 beq @free
 dey
 bpl :-
 rts
@free: sty sj
 lda #SFX_BALL
 sta sfxq
 lda #10
 sta spd_
 SUB16 floorz,wz,tm_
 lda tm_+1
 sta sz_
 lda #0
 jsr place
 ldx mi
 lda mz,x
 sta mz+NW,y
aimv: ; ---- spd_ units a tic toward dx_, dy_, dz_: each part over the length, about the larger + 3/8 of the other
 lda adx
 cmp ady
 lda adx+1
 sbc ady+1
 bcc :+
 MOV16 adx,k2
 MOV16 ady,k1
 jmp :++
: MOV16 ady,k2
 MOV16 adx,k1
: jsr slim         ; k1 = 3/8
 ADD16 k2,k1
 MOV16 adx,mr
 lda dx_+1
 jsr speed
 sta ovxl,y
 txa
 sta ovxh,y
 MOV16 ady,mr
 lda dy_+1
 jsr speed
 sta ovyl,y
 txa
 sta ovyh,y
 MOV16 dz_,mr
 lda sz_
 jsr speed
 sta ovzl,y
 txa
 sta ovzh,y
 rts
speed: pha         ; mr of k2, sign in A -> X and A = spd_ * mr / k2, 8.8; Y = sj
 lda k2
 ora k2+1
 beq @full
 lda mr
 cmp k2
 lda mr+1
 sbc k2+1
 bcs @full
 MOV16 k2,mq
 lda #0
 sta mr+2
 sta mr+3
 sta mq+2
 sta mq+3
 jsr part2
 jmp :+
@full: lda #255
 sta rt
: lda rt
 sta $5205
 lda spd_
 sta $5206
 MOV16 $5205,tm_
 pla
 bpl :+
 NEG16 tm_
: ldx tm_+1
 lda tm_
 ldy sj
 rts
; ---- what flies, X: for all the tics, or it bursts
fly: cmp #2
 bcc @go
 ldy okd,x
 lda otm,x
 sta sn
 sec
 sbc ntic
 bcs :+
 lda #0
: sta otm,x
 cpy #3            ; the BFG, 16 tics after: its light on all that the player has in front
 bne :+
 cmp #33
 bcs :+
 lda sn
 cmp #33
 bcc :+
 jsr spray
 ldy okd,x
: lda otm,x
 beq @off
 lda odur,y
 sec
 sbc otm,x
 sta sn
 lda obur,y
 sta opc,x
@p: lda sn
 sec
 sbc oper,y
 bcc :+
 sta sn
 lda opc,x
 cmp olast,y
 beq :+
 inc opc,x
 bne @p
: rts
@off: lda #0
 sta ost,x
 lda #255
 sta mz+NW,x
 rts
@go: ldy okd,x
 lda obase,y
 cmp opc,x
 bne :+
 adc oalt,y        ; the carry is set
 sbc #0
: sta opc,x
 lda ntic
 bne :+
 rts
: lda oxl,x
 sta rx0
 lda oxh,x
 sta rx0+1
 lda oyl,x
 sta ry0
 lda oyh,x
 sta ry0+1
 lda ozl,x
 sta rz0
 lda ozh,x
 sta rz0+1
 lda ovxl,x
 sta ma
 lda ovxh,x
 jsr long
 MOV16 rx0,rx1
 ADD16 rx1,mr+1
 ldx mi
 lda ovyl,x
 sta ma
 lda ovyh,x
 jsr long
 MOV16 ry0,ry1
 ADD16 ry1,mr+1
 ldx mi
 lda ovzl,x
 sta ma
 lda ovzh,x
 jsr long
 MOV16 rz0,rz1
 ADD16 rz1,mr+1
 lda #1
 sta ral
 sta rmd
 jsr ray
 lda ntic            ; tics before the wall
 ldx rmin
 cpx #255
 beq :+
 sta $5205
 stx $5206
 lda $5206
: sta lf
 ldx mi
 lda okd,x
 beq @tic
 jsr along_        ; whom it may touch
 ldx mi
@tic: lda lf
 bne *+5
 jmp @there
 dec lf
 clc
 lda oxf,x
 adc ovxl,x
 sta oxf,x
 lda oxl,x
 adc ovxh,x
 sta oxl,x
 lda ovxh,x
 jsr sign
 adc oxh,x
 sta oxh,x
 clc
 lda oyf,x
 adc ovyl,x
 sta oyf,x
 lda oyl,x
 adc ovyh,x
 sta oyl,x
 lda ovyh,x
 jsr sign
 adc oyh,x
 sta oyh,x
 clc
 lda ozf,x
 adc ovzl,x
 sta ozf,x
 lda ozl,x
 adc ovzh,x
 sta ozl,x
 lda ovzh,x
 jsr sign
 adc ozh,x
 sta ozh,x
 lda okd,x
 beq :+
 jsr feels
 bcc @tic
 jmp @burn
: lda health
 bne *+5
 jmp @tic
 lda oxl,x         ; on the player? 6 + 16 units
 sec
 sbc pxl
 tay
 lda oxh,x
 sbc pxh
 jsr on22
 bcc *+5
 jmp @tic
 lda oyl,x
 sec
 sbc pyl
 tay
 lda oyh,x
 sbc pyh
 jsr on22
 bcc *+5
 jmp @tic
 lda ozl,x
 sec
 sbc floorz
 tay
 lda ozh,x
 sbc floorz+1
 beq :+
 cmp #$FF
 beq *+5
 jmp @tic
 cpy #<-8
 bcs *+5
 jmp @tic
 bcs @hit
: cpy #TALL
 bcc *+5
 jmp @tic
@hit: lda #8
 jsr points
 jmp @burn
@there: lda rmin
 cmp #255
 bne @burn
 jsr @zone
 lda ozl,x         ; the floor or the ceiling
 cmp secfl,y
 lda ozh,x
 sbc secfh,y
 bvc :+
 eor #$80
: bmi @burn1
 lda ozl,x
 clc
 adc #8
 sta tm_
 lda ozh,x
 adc #0
 sta tm_+1
 lda seccl,y
 cmp tm_
 lda secch,y
 sbc tm_+1
 bvc :+
 eor #$80
: bmi @burn1
 rts
@burn: jsr @zone
@burn1: ldx mi
 ldy okd,x
 lda #2
 sta ost,x
 lda obur,y
 sta opc,x
 lda odur,y
 sta otm,x
 lda health        ; not over the cry of the player
 beq :+
 lda osnd,y
 sta sfxq
: cpy #1
 beq :+
 rts
: stx px4          ; ---- the rocket: 128 points less the distance, for all and for the player
 lda oxl,x
 sta p4x
 lda oxh,x
 sta p4x+1
 lda oyl,x
 sta p4y
 lda oyh,x
 sta p4y+1
 lda ozl,x
 sta rz1
 clc
 adc #8
 sta rz1+2
 lda ozh,x
 sta rz1+1
 adc #0
 sta rz1+3
 ldx #NM
 jsr blasts
 ldx px4
 stx mi
 rts
@zone: ldx mi
 lda oxl,x
 sta qx
 lda oxh,x
 sta qx+1
 lda oyl,x
 sta qy
 lda oyh,x
 sta qy+1
 jsr locate
 ldx mi
 lda qz
 sta mz+NW,x
 ldy qs_
 rts
; ---- those that the shot may touch on its way, the box rxl-ryh: no more than 4
along_: SUBK rxl,33,rxl
 SUBK ryl,33,ryl
 lda #33
 clc
 adc rxh
 sta rxh
 bcc :+
 inc rxh+1
: lda #33
 clc
 adc ryh
 sta ryh
 bcc :+
 inc ryh+1
: lda #0
 sta px4
 ldx #NM-1
@l: lda gone+NPICK,x
 bne @n
 jsr there
 LESS mxu,rxl
 bcs @n
 LESS rxh,mxu
 bcs @n
 LESS myu,ryl
 bcs @n
 LESS ryh,myu
 bcs @n
 ldy px4
 txa
 sta cid,y
 lda mxu
 sta cxl,y
 lda mxu+1
 sta cxh,y
 lda myu
 sta cyl,y
 lda myu+1
 sta cyh,y
 lda wz
 sta czl,y
 lda wz+1
 sta czh,y
 inc px4
 cpy #3
 beq @o
@n: dex
 bmi @o
 jmp @l
@o: rts
; does shot X touch one of them? carry set: yes, and it has felt it
feels: ldy px4
@c: dey
 bpl :+
 clc
 rts
: lda cid,y
 cmp #NW
 lda #32           ; 11 or 13 units and 20, or the 10 of a barrel
 bcc :+
 lda #22
: sta thr
 lda oxl,x
 sec
 sbc cxl,y
 sta tm_
 lda oxh,x
 sbc cxh,y
 jsr @in
 bcs @c
 lda oyl,x
 sec
 sbc cyl,y
 sta tm_
 lda oyh,x
 sbc cyh,y
 jsr @in
 bcs @c
 lda #TALL
 sta thr
 lda ozl,x
 sec
 sbc czl,y
 sta tm_
 lda ozh,x
 sbc czh,y
 bpl :+
 lda tm_           ; under its feet: 8 units
 cmp #<-8
 bcc @c
 bcs @hit
: jsr @in
 bcs @c
@hit: lda cid,y
 pha
 lda okd,x
 cmp #2
 beq @plasma
 bcs :+
 jsr mrand         ; the rocket: 20 times 1 to 8, but no more than 128 for life.s
 and #7
 cmp #6
 bcs :+
 adc #1
 sta $5205
 lda #20
 sta $5206
 lda $5205
 jmp @do
: lda #128
@do: tay
 pla
 tax
 tya
 jsr harm
 ldx mi
 sec
 rts
@plasma: lda omu,x  ; 5 times 1 to 8, for each of them
 sta sj
 lda #5
 sta sn
: jsr mrand
 and #7
 sta tm_
 asl
 asl
 adc tm_
 adc sn
 sta sn
 dec sj
 beq :+
 lda sn
 adc #5
 sta sn
 bpl :-
 lda #128
 sta sn
: lda sn
 bpl @do
 lda #128
 bne @do
@in: beq :+        ; A and tm_ = a distance: carry clear when less than thr
 cmp #$FF
 bne :++
 lda tm_
 eor #$FF
 cmp thr
 rts
: lda tm_
 cmp thr
 rts
: sec
 rts
; ---- the light of BFG X: what the player sees within 45 degrees of its way and 1024 units
spray: stx px4
 ldx #NM-1
@m: stx mi
 lda gone+NPICK,x
 beq :+
@far: jmp @n
: jsr there
 SUB16 mxu,pxl,dx_
 SUB16 myu,pyl,dy_
 jsr far
 lda md+1
 cmp #4
 bcs @far
 MOV16 dy_,k1
 MOV16 dx_,k2
 ldx px4           ; its way turned by 45 degrees to one side, and to the other
 lda ovxl,x
 clc
 adc ovyl,x
 sta rgx
 lda ovxh,x
 adc ovyh,x
 sta rgx+1
 lda ovxl,x
 sec
 sbc ovyl,x
 sta rgy
 lda ovxh,x
 sbc ovyh,x
 sta rgy+1
 MOV16 rgx,ldx_
 MOV16 rgy,ldy_
 NEG16 ldy_
 jsr cross_
 bmi @far2
 MOV16 rgy,ldx_
 MOV16 rgx,ldy_
 jsr cross_
 bmi :+
@far2: jmp @n
:
 lda md+1
 sta lf
 jsr sight
 bcs @n
 lda lf            ; from near, many of its rays
 cmp #2
 lda #128
 bcc :+
 jsr mrand
 and #63
 clc
 adc #35
: ldx mi
 jsr harm
 jsr freeb
 bcs @n
 sty sj
 SUBK wz,18,wz
 lda #1            ; as something that flies, but it only shines
 jsr place
 lda #4
 sta okd,y
 lda #2
 sta ost,y
 lda obur+4
 sta opc,y
 lda odur+4
 sta otm,y
 MOV16 mxu,qx
 MOV16 myu,qy
 jsr locate
 ldy sj
 lda qz
 sta mz+NW,y
@n: ldx mi
 dex
 bmi :+
 jmp @m
: ldx px4
 stx mi
 rts
sign: php          ; the byte above A, keeping the carry
 asl
 lda #0
 bcc :+
 lda #255
: plp
 rts
long: sta ma+1     ; mr = ma * ntic
 lda ntic
 sta mb
 lda #0
 sta mb+1
 jmp mmul
on22: beq :+
 cmp #$FF
 bne @far
 tya
 eor #$FF
 cmp #22
 rts
: cpy #22
 rts
@far: sec
 rts
; ---- the noise of a shot: from the sector of the player to those that touch it, if there is a way open
hearing: ldx #87
 lda #0
: sta SNDS,x
 dex
 bpl :-
 ldx sec_
 lda #1
 sta SNDS,x
@again: lda #0
 sta sn
 sta sj
@p: ldx sj
 ldy spa,x
 lda spb,x
 tax
 lda SNDS,y
 eor SNDS,x
 beq @n
 sty L_+9
 stx L_+10
 jsr hole
 LESS ob,ot
 bcc @n
 ldy L_+9
 ldx L_+10
 lda #1
 sta SNDS,y
 sta SNDS,x
 sta sn
@n: inc sj
 lda sj
 cmp #<NPAIR
 bne @p
 lda sn
 bne @again
 ldx #NW-1
: ldy wsec,x
 lda SNDS,y
 beq :+
 lda wfl,x
 ora #4
 sta wfl,x
: dex
 bpl :--
 rts
; ---- barrel X bursts: the monsters near it lose points. Run by events.s
burst: stx px4
 jsr there
 MOV16 mxu,p4x
 MOV16 myu,p4y
 lda wz
 clc
 adc #4
 sta rz1
 lda wz+1
 adc #0
 sta rz1+1
 lda wz
 clc
 adc #38
 sta rz1+2
 lda wz+1
 adc #0
 sta rz1+3
 ldx #NW-1         ; the other barrels feel it from life.s, the player from events.s
 jsr blasts
 ldx px4
 rts
blasts:            ; ---- a blast at p4x, p4y, between the two heights rz1: things X to 0, NM is the player
@m: stx mi
 cpx #NM
 beq :+
 lda gone+NPICK,x
 beq :+
@far: jmp @n
: jsr there
 SUB16 p4x,mxu,dx_
 SUB16 p4y,myu,dy_
 jsr far
 lda adx           ; the larger side, less what it has around itself
 cmp ady
 lda adx+1
 sbc ady+1
 bcs :+
 MOV16 ady,adx
: lda adx+1
 bne @far
 ldy #20
 ldx mi
 cpx #NW
 bcc :+
 ldy #10
 cpx #NM
 bne :+
 ldy #16
: sty sn
 lda adx
 sec
 sbc sn
 bcs :+
 lda #0
: cmp #128
 bcs @far
 eor #$FF
 sec
 adc #128
 sta lf
 jsr eyes_
 MOV16 p4x,rx1
 MOV16 p4y,ry1
 lda #3
 sta ral
 jsr ray
 bcs @n
 ldx mi
 lda lf
 cpx #NM
 bne :+
 ldy health
 beq @n
 jsr wound
 jmp @n
: jsr harm
@n: ldx mi
 dex
 bmi :+
 jmp @m
: rts
.popseg
