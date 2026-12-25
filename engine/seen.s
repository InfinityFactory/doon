; NDooM - monsters and objects: which are in sight, how large, and between which lines. Run by view.s when a zone is reached, before its walls:
; what is open then is what the thing can be seen through. In the bank of the view
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
FW=$C000           ; tables of things.py: pictures
FOX=$C100
FOY=$C200
FHI=$C300
FBK=$C400
FLO_=$C500
FHI_=$C600
FPL=$C700
FRM=$C800
FMI=$CC00          ; frames: the mirrored ones
TNX=$CC80          ; the level
THD=$CD00
TXL=$CE00
TXH=$CE80
TYL=$CF00
TYH=$CF80
TFR=$D000
TAN=$D080
; names for this part, in the place of what a wall uses
tc=nseg            ; thing
tb=flcol           ; first of this zone
tf_=clcol          ; its picture
tmi=markc          ; 1 mirrored
tstep=vv           ; rows of the picture for each line, 8.8
tscale=dv          ; lines for each row, 8.8
twd=solid
tht=isup
tox=islo
trow=ly            ; 8.8
tend=ly+2
tdir=ly+3
tpp=segp
twp=wa
tbk=wb
tid=ld
tr1=ld+1
tlit=ld+2
tpl=ld+3
tad=ld+4
tmob=ly+6          ; which of those that move
ttan=ly+7          ; where it looks
tleaf: lda #THTB   ; X = zone
 sta $5116
 lda THD,x
 sta tc
 bpl :++
 txa               ; or something that moves
 ldy #NW+NB-1
: cmp mz,y
 beq :+
 dey
 bpl :-
 rts
: stx tdir+1
 lda #NODB
 sta $5116
 ldy SSEC,x
 sty tdir+2
 lda secfl,y
 sta h0
 lda secfh,y
 sta h0+1
 lda #THRAM
 sta b8
 sta $5114
 lda tn
 sta tb
@next: ldy tc
 bmi @mob
 jsr one
 lda #THTB
 sta $5116
 ldx tc
 lda TNX,x
 sta tc
 jmp @next
@mob: ldx #NW+NB-1  ; ---- what moves
@m: lda mz,x
 cmp tdir+1
 bne @mn
 stx tmob
 cpx #NW
 bcs @ball
 ldy wsec,x        ; on the floor of its sector, or a step above
 lda secfl,y
 clc
 adc wdz,x
 sta h0
 lda secfh,y
 adc #0
 sta h0+1
 ldy mdrop,x       ; what the dead leave, over the body
 bmi :+
 lda gone,y
 bmi :+
 sty tc
 jsr onem
 ldx tmob
: txa
 clc
 adc #NPICK
 sta tc
 jsr onem
 jmp @mo
@ball: lda ozl-NW,x
 sta h0
 lda ozh-NW,x
 sta h0+1
 lda #BALLT
 clc
 adc opc-NW,x
 sta tc
 jsr onem
@mo: ldx tmob
@mn: dex
 bpl @m
 ldx tdir+1
 rts
onem: lda tn       ; one that moves: place and direction are in RAM
 cmp #MAXT
 bcc :+
@no: rts
: lda #THTB
 sta $5116
 ldy tmob
 cpy #NW
 bcs @ball
 lda #4
 sec
 sbc wfac,y
 sta ttan
 lda wxl,y
 sec
 sbc pxq
 sta ma
 lda wxh,y
 sbc pxq+1
 sta ma+1
 lda wyl,y
 sec
 sbc pyq
 sta mb
 lda wyh,y
 sbc pyq+1
 sta mb+1
 jmp common
@ball: lda #4
 sec
 sbc ofac-NW,y
 sta ttan
 lda oxl-NW,y
 sta ma
 lda oxh-NW,y
 sta ma+1
 lda oyl-NW,y
 sta mb
 lda oyh-NW,y
 sta mb+1
 .repeat 2
 asl ma
 rol ma+1
 asl mb
 rol mb+1
 .endrepeat
 SUB16 ma,pxq,ma
 SUB16 mb,pyq,mb
 jmp common
one: lda tn
 cmp #MAXT
 bcc :+
@no0: rts
: lda #THTB
 sta $5116
 ldy tc
 lda gone,y        ; taken
 bmi @no0
 lda TAN,y
 sta ttan
 lda TXL,y
 sec
 sbc pxq
 sta ma
 lda TXH,y
 sbc pxq+1
 sta ma+1
 lda TYL,y
 sec
 sbc pyq
 sta mb
 lda TYH,y
 sbc pyq+1
 sta mb+1
common: lda #0
 sta uu
 sta uu+1
 sta zz
 sta zz+1
 jsr turn
 lda zz+1          ; behind, or nearer than 16 units
 bmi @no0
 bne :+
 lda zz
 cmp #64
 bcc @no0
: COPY zz,tz,2
 lda uu+1
 bpl :+
 sec
 lda #0
 sbc uu
 sta tu
 lda #0
 sbc uu+1
 sta tu+1
 jmp :++
@no0: rts
: sta tu+1
 lda uu
 sta tu
: lda tu+1         ; far out on a side
 lsr
 sta t1_
 lda tu
 ror
 cmp zz
 lda t1_
 sbc zz+1
 bcs @no0
 jsr persp
 COPY ps+1,tscale,2
 COPY tu,ma,2
 jsr umul
 ; ---- m3 = its column, 16.8
 bit uu+1
 bmi :+
 lda mr+2
 sta m3
 lda mr+3
 clc
 adc #52
 sta m3+1
 lda #0
 beq :++
: sec
 lda #0
 sbc mr+2
 sta m3
 lda #52
 sbc mr+3
 sta m3+1
 lda #0
 sbc #0
: sta m3+2
 lda m3
 clc
 adc bias
 sta m3
 lda m3+1
 adc bias+1
 sta m3+1
 lda bias+1
 adc m3+2
 sta m3+2
 ; ---- which of its eight sides: the direction from the eye, 512 to a turn
 ldx m3+1
 lda m3+2
 beq :+
 ldx #0
: cpx #103
 bcc :+
 ldx #103
: lda #COLB
 sta $5116
 lda SKYX,x
 ldy #0
 cpx #52
 bcc :+
 ora #$80
 dey
: sta t0_
 sty t1_
 lda angh
 lsr
 sta t2_
 lda angl
 ror
 clc
 adc t0_
 sta t0_
 lda t2_
 adc t1_
 sta t1_
 lda t0_
 clc
 adc #32
 sta t0_
 bcc :+
 inc t1_
: lsr t1_
 ror t0_
 lda t0_
 lsr
 lsr
 lsr
 lsr
 lsr
 sta t0_
 lda #THTB
 sta $5116
 ldy tc
 lda t0_
 clc
 adc ttan
 and #7
 sta t0_
 tax
 ; ---- its picture
 lda TFR,y
 cpy #NPICK        ; those that can be hit may have another one
 bcc @tf
 cpy #NSHOOT
 bcs @tf
 lda tfrd-NPICK,y
 bne @tf
 lda TFR,y
@tf: tay
 lda FMI,y
: cpx #0
 beq :+
 lsr
 dex
 bpl :-
: and #1
 sta tmi
 lda #0
 sta p1_+1
 tya
 asl
 rol p1_+1
 asl
 rol p1_+1
 asl
 rol p1_+1
 ora t0_
 sta p1_
 lda p1_+1
 ora #>FRM
 sta p1_+1
 ldy #0
 lda (p1_),y
 sta tf_
 tay
 lda FW,y
 sta twd
 lda FHI,y
 sta tht
 lda FBK,y
 clc
 adc #THINGB
 sta tbk
 lda FLO_,y
 sta tad
 lda FHI_,y
 sta tad+1
 lda FPL,y
 sta tpl
 lda FOX,y
 ldx tmi
 beq :+
 lda twd
 sec
 sbc FOX,y
: sta tox
 ; ---- height of its top less the eye
 lda h0
 clc
 adc FOY,y
 sta q1
 lda h0+1
 adc #0
 sta q1+1
 lda q1
 sec
 sbc eye
 sta q1
 lda q1+1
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
: ; ---- step = distance / 104
 lda zz
 sta $5205
 lda #157
 sta $5206
 lda $5205
 asl               ; half a unit more
 lda $5206
 adc #0
 sta tstep
 lda zz+1
 sta $5205
 lda $5205
 clc
 adc tstep
 sta tstep
 lda $5206
 adc #0
 sta tstep+1
 lda zz+1
 lsr
 clc
 adc tstep
 sta tstep
 bcc :+
 inc tstep+1
: ; ---- left end = column - tox * scale
 lda tox
 sta q4            ; its sign
 bpl :+
 eor #$ff
 clc
 adc #1
: sta $5205
 lda tscale
 sta $5206
 lda $5205
 sta mq
 lda $5206
 sta mq+1
 lda tscale+1
 sta $5206
 lda $5205
 clc
 adc mq+1
 sta mq+1
 lda $5206
 adc #0
 sta mq+2
 bit q4
 bmi :+
 sec
 .repeat 3,I
 lda m3+I
 sbc mq+I
 sta m3+I
 .endrepeat
 jmp :++
: clc
 .repeat 3,I
 lda m3+I
 adc mq+I
 sta m3+I
 .endrepeat
: lda #103
 jsr first         ; x1, and the place in the picture there
 bcs @no
 stx x1
 cmp twd
 bcs @no
 sta zz+1          ; the distance is not needed any more, but for the order: in tz
 lda mr+1
 sta zz
 jmp :+
@no: rts
: ; ---- top = 64 - height * scale
 lda #COLB
 sta $5116
 COPY ps,m3,3
 jsr mulh
 bit q2
 bmi :+
 sec
 lda #0
 sbc m3
 sta m3
 lda #64
 sbc m3+1
 sta m3+1
 lda #0
 sbc m3+2
 sta m3+2
 jmp :++
: lda m3+1
 clc
 adc #64
 sta m3+1
 bcc :+
 inc m3+2
: lda #127
 jsr first
 bcs @no
 stx tr1
 cmp tht
 bcs @no
 sta trow+1
 lda mr+1
 sta trow
 ; ---- its light
 ldx tdir+2
 lda SLI,x
 lsr
 lsr
 clc
 adc #>LT
 sta p1_+1
 lda SLI,x
 lsr
 ror
 ror
 and #$c0
 sta p1_
 ldy tstep+1
 cpy #64
 bcc :+
 ldy #63
: ldx #0
 lda (p1_),y
 cmp #64
 bcs :+
 lda tpl
 cmp #2            ; blue, and the red and the skin of the zombies, stay as they are
 bcs :+
 ldx #2
: stx tlit
 ; ---- its columns: the lines that are open there
 ldx tn
 stx tid
 txa
 asl
 ora #>tr
 sta tpp+1
 sta twp+1
 inc twp+1
 lda #0
 sta tpp
 sta twp
 sta gotx
 lda zz
 sta tul,x
 lda zz+1
 sta tuh,x
 ldx x1
@c: txa            ; bottom, then top
 tay
 lda botc,x
 sta (twp),y
 cmp topc,x
 beq :+
 inc gotx
: tya
 ora #128
 tay
 lda topc,x
 sta (tpp),y
 inx
 cpx #104
 bcs @ce
 lda zz
 adc tstep         ; carry clear
 sta zz
 lda zz+1
 adc tstep+1
 bcs @ce
 sta zz+1
 cmp twd
 bcc @c
@ce: stx x2
 lda gotx
 bne :+
 rts
:
 ; ---- its lines
 lda #104
 sta twp           ; rows: their first line
 lda #0
 sta tend          ; rows done
 ldx tr1
@l: ldy tend
 cpy trow+1
 beq :+
 bcs :++
: txa
 sta (twp),y
 iny
 cpy trow+1
 beq :-
 bcc :-
: sty tend
 txa
 tay
 lda trow+1
 sta (tpp),y
 inx
 bmi @le
 lda trow
 clc
 adc tstep
 sta trow
 lda trow+1
 adc tstep+1
 bcs @le
 sta trow+1
 cmp tht
 bcc @l
@le: ldy tend
: txa
 sta (twp),y
 cpy tht
 beq :+
 iny
 bcc :-
: ; ---- noted down
 txa
 ldx tid
 sta tl2,x
 lda tr1
 sta tl1,x
 lda tc
 sta tth,x
 lda x1
 sta tx1,x
 lda x2
 sta tx2,x
 lda tstep
 sta tsl_,x
 lda tstep+1
 sta tsh_,x
 lda tbk
 sta tfb,x
 lda tad
 sta tfl_,x
 lda tad+1
 sta tfh,x
 lda twd
 sta tw,x
 lda tpl
 sta tp_,x
 lda tmi
 sta tm,x
 lda tlit
 sta tlt,x
 lda tstep         ; the step grows with the distance
 sta tzl,x
 lda tstep+1
 sta tzh,x
 ; ---- in its place among the ones of this zone
 ldy tid
@o: cpy tb
 beq @here
 ldx ord-1,y
 lda tstep
 cmp tzl,x
 lda tstep+1
 sbc tzh,x
 bcs @here
 txa
 sta ord,y
 dey
 jmp @o
@here: lda tid
 sta ord,y
 inc tn
 rts
; m3 = where it begins, 16.8; A = last place -> X = first place whose middle is after it, A and mr+1 = how far in the picture; carry set: none
first: sta t7_
 ldx #0
 lda m3+2
 bmi @neg
 bne @out
 lda m3
 clc
 adc #127
 lda m3+1
 adc #0
 bcs @out
 tax
 cpx t7_
 beq @neg
 bcs @out
@neg: sec          ; x + 1/2 - begin
 lda #128
 sbc m3
 sta ma
 txa
 sbc m3+1
 sta ma+1
 lda #0
 sbc m3+2
 bne @out
 stx t6_
 COPY tstep,mb,2
 jsr umul
 ldx t6_
 lda mr+3
 bne @out
 lda mr+2
 clc
 rts
@out: sec
 rts
