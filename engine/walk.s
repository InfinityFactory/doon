; DooN - the player among the real lines of the map: walks, climbs steps up to 24, slides on walls, opens doors, calls lifts.
; Everything goes by time, not by images. Buttons: arrows walk and turn, B with left and right steps aside, START opens.
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
; held is filled from the last bit read: 0 right, 1 left, 2 down, 3 up, 4 start, 5 select, 6 B, 7 A
.code
player:
 lda #GEOB
 sta $5115
 lda took          ; how long the last image took
 sta ticks
 lda pside
 tax
 eor #8
 sta pside
 ldy #0
: lda held,x
 sta hh,y
 lda #0
 sta held,x
 inx
 iny
 cpy #8
 bne :-
 ldx #0
 lda pside
 bne :+
 inx
: lda hits,x
 sta hit
 lda #0
 sta hits,x
 lda health
 bne @alive
 lda hit           ; dead: START starts the level over
 and #$10
 beq :+
 jmp reset2
: ldx #7
: sta hh,x
 dex
 bpl :-
 sta hit
@alive:
 ; ---- turn: 5 of 1024 for each frame, less for a short touch
 lda hh+6
 bne @noturn
 lda hh+1
 sec
 sbc hh
 sta t0_
 ldx #0
 bcs :+
 dex
: stx t1_
 asl
 rol t1_
 asl
 rol t1_
 clc
 adc t0_
 sta t2_
 lda t1_
 ldx hh
 cpx hh+1
 bcc @pos
 beq @noturn
 adc #$ff          ; carry of the low byte and the sign of the difference
 clc
 jmp @add
@pos: adc #0
@add: sta t3_
 lda angl
 clc
 adc t2_
 sta angl
 lda angh
 adc t3_
 and #3
 sta angh
@noturn:
 lda #0
 jsr trig
 sta sinm
 sty sins
 lda #1
 jsr trig
 sta cosm
 sty coss
 ; ---- walk
 lda #0
 ldx #5
: sta dxv,x
 dex
 bpl :-
 lda hh+3
 sec
 sbc hh+2
 jsr dist
 beq :+
 lda cosm
 ldy coss
 ldx #0
 jsr along
 lda sinm
 ldy sins
 ldx #3
 jsr along
: lda hh+6
 beq @go
 lda hh
 sec
 sbc hh+1          ; to the right: sine, less cosine
 jsr dist
 beq @go
 lda sinm
 ldy sins
 ldx #0
 jsr along
 lda coss
 eor #$80
 tay
 lda cosm
 ldx #3
 jsr along
@go: jsr movers
 lda #0
 sta using
 lda #1
 sta steps
@half: lda dxv+2      ; short steps, none longer than 12
 jsr small
 bcs @d
 lda dyv+2
 jsr small
 bcs @d
 lda dxv+1
 ldx dxv+2
 jsr sizeof_
 cmp #12
 bcs @d
 lda dyv+1
 ldx dyv+2
 jsr sizeof_
 cmp #12
 bcc @walk
@d: asl steps
 ldx #0
 jsr halve
 ldx #3
 jsr halve
 jmp @half
@walk: lda dxv
 ora dxv+1
 ora dxv+2
 ora dyv
 ora dyv+1
 ora dyv+2
 bne @step
 jmp @still
@step: jsr trial
 jsr addx
 jsr addy
 jsr try
 bcc @ok
 jsr trial
 jsr addx
 jsr try
 bcc @ok
 jsr trial
 jsr addy
 jsr try
 bcs @next
@ok: ldx #5
: lda npos,x
 sta pxf,x
 dex
 bpl :-
 MOV16 tfl,floorz
 jsr grab
@next: dec steps
 bne @step
@still: jsr trial     ; the floor may have moved
 jsr try
 MOV16 tfl,floorz
 ; ---- something to open?
 lda hit
 and #$10
 beq @nouse
 lda #20         ; two looks, 20 and 40 ahead: from the wall one leans on to 56
 sta t6_
 jsr trial
 lda #0
 ldx #5
: sta dxv,x
 dex
 bpl :-
 lda cosm
 ldy coss
 ldx #0
 jsr along
 lda sinm
 ldy sins
 ldx #3
 jsr along
 jsr addx
 jsr addy
 lda #$40
 sta using
 jsr try
 jsr addx
 jsr addy
 jsr try
@nouse: lda fresh_
 beq :+
 jsr panel_
:
 ; ---- where: zone, height of the eyes
 lda #NODB
 sta $5116
 ldx #235
@n: jsr side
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
@leaf: stx sub
 lda SSEC,x
 sta sec_
 lda #EYE
 ldx health
 bne :+
 lda #DEADEYE
: clc
 adc floorz
 sta eye
 lda floorz+1
 adc #0
 sta eye+1
 rts
; A frames, with sign -> t6_ units (3 a frame), t7_ sign, zero flag when none
dist: ldx #0
 bcs :+
 eor #$ff
 adc #1
 ldx #$80
: stx t7_
 cmp #64
 bcc :+
 lda #63
: sta t6_
 asl
 adc t6_
 sta t6_
 rts
; dxv+X += t6_ * A, sign Y and t7_
along: sta $5205
 lda t6_
 sta $5206
 tya
 eor t7_
 bmi @m
 lda $5205
 clc
 adc dxv,x
 sta dxv,x
 lda $5206
 adc dxv+1,x
 sta dxv+1,x
 bcc :+
 inc dxv+2,x
: rts
@m: lda dxv,x
 sec
 sbc $5205
 sta dxv,x
 lda dxv+1,x
 sbc $5206
 sta dxv+1,x
 bcs :+
 dec dxv+2,x
: rts
small: beq :+          ; carry when it is more than a byte with its sign
 cmp #$ff
 beq :+
 sec
 rts
: clc
 rts
sizeof_: cpx #$80
 bcc :+
 eor #$ff
: rts
halve: lda dxv+2,x
 cmp #$80
 ror dxv+2,x
 ror dxv+1,x
 ror dxv,x
 rts
trial: ldx #5
: lda pxf,x
 sta npos,x
 dex
 bpl :-
 rts
addx: ldx #0
 beq add3
addy: ldx #3
add3: lda npos,x
 clc
 adc dxv,x
 sta npos,x
 lda npos+1,x
 adc dxv+1,x
 sta npos+1,x
 lda npos+2,x
 adc dxv+2,x
 sta npos+2,x
 rts
; can the player be at npos? carry clear: yes. tfl = floor there, tce = ceiling. With using: only opens what is there
try: MOV16 npos+1,qx
 MOV16 npos+4,qy
 lda qx
 sec
 sbc #FAT
 sta bx0
 lda qx+1
 sbc #0
 sta bx0+1
 lda qx
 clc
 adc #FAT
 sta bx1
 lda qx+1
 adc #0
 sta bx1+1
 lda qy
 sec
 sbc #FAT
 sta by0
 lda qy+1
 sbc #0
 sta by0+1
 lda qy
 clc
 adc #FAT
 sta by1
 lda qy+1
 adc #0
 sta by1+1
 ; floor and ceiling under the middle
 lda #NODB
 sta $5116
 ldx #235
@n: jsr sideq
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
@leaf: ldy SSEC,x
 lda secfl,y
 sta tfl
 lda secfh,y
 sta tfl+1
 lda seccl,y
 sta tce
 lda secch,y
 sta tce+1
 lda #0
 sta block
 ; the square of the map: x + 768, y + 4864, by 128
 lda #BLKB
 sta b8
 sta $5114
 lda #LINB
 sta $5116
 lda qy
 asl
 lda qy+1
 adc #0
 lda qy
 asl
 lda qy+1
 rol
 sec
 sbc #<(-38)
 sta t0_           ; row
 lda #0
 sta p1_
 sta p1_+1
 ldx #CELLSX
: lda p1_
 clc
 adc t0_
 sta p1_
 bcc *+4
 inc p1_+1
 dex
 bne :-
 lda qx
 asl
 lda qx+1
 rol
 clc
 adc #6
 clc
 adc p1_
 sta p1_
 lda p1_+1
 adc #>blk
 sta p1_+1
 ldy #0
 lda (p1_),y
 sta lp_
 lda p1_
 clc
 adc #<CELLS
 sta p1_
 lda p1_+1
 adc #>CELLS
 sta p1_+1
 lda (p1_),y
 sta lp_+1
@line: MOV16 lp_,p1_
 ldy #1
 lda (p1_),y
 beq @end
 tax
 dey
 lda (p1_),y
 sta p1_
 stx p1_+1
 lda lp_
 clc
 adc #2
 sta lp_
 bcc :+
 inc lp_+1
: ldy #11
: lda (p1_),y
 sta ln,y
 dey
 bpl :-
 jsr touch
 bcs @line
 jsr meet
 jmp @line
@end: lda using
 bne @yes
 lda block
 bne @no
 ; room for the body, and no step above 24
 SUB16 tce,tfl,k1
 lda k1+1
 bmi @no
 bne :+
 lda k1
 cmp #TALL
 bcc @no
: SUB16 tce,floorz,k1
 lda k1+1
 bmi @no
 bne :+
 lda k1
 cmp #TALL
 bcc @no
: SUB16 tfl,floorz,k1
 lda k1+1
 bmi @yes
 bne @no
 lda k1
 cmp #25
 bcs @no
@yes: clc
 rts
@no: sec
 rts
; does the square around the player touch line ln? carry clear: yes
touch: LESS bx0,ln+2
 bcc @out
 LESS ln,bx1
 bcc @out
 LESS by0,ln+6
 bcc @out
 LESS ln+4,by1
 bcc @out
 lda ln+8
 and #3
 bne :+
 clc
 rts
@out: sec
 rts
: pha
 SUB16 ln+2,ln,ldx_
 SUB16 ln+6,ln+4,ldy_
 pla
 lsr
 bcc @down
 SUB16 by1,ln+4,k1
 SUB16 bx0,ln,k2
 jsr products
 bmi @out
 SUB16 by0,ln+4,k1
 SUB16 bx1,ln,k2
 jsr products
 bmi *+5
 jmp @out
 clc
 rts
@down: SUB16 by1,ln+6,k1
 SUB16 ln,bx1,k2
 jsr products
 bpl *+5
 jmp @out
 SUB16 by0,ln+6,k1
 SUB16 ln,bx0,k2
 jsr products
 bmi *+5
 jmp @out
 clc
 rts
; sign of ldx_ * k1 - ldy_ * k2
products: MOV16 ldx_,ma
 MOV16 k1,mb
 jsr smul
 COPY mr,mq,4
 MOV16 ldy_,ma
 MOV16 k2,mb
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
: rts
; line ln is under the player
meet: lda ln+11
 beq me_wall
 bit using
 bvs me_use
 tax
 bpl me_wall
 and #$3f
 tay
 lda mst,y         ; a line to walk on
 bne me_wall
 lda #1
 sta mst,y
me_wall: lda using
 bne me_o
 lda ln+8
 bpl :+
 sta block
 rts
: ldy ln+9
 jsr narrow
 ldy ln+10
narrow: lda tfl
 cmp secfl,y
 lda tfl+1
 sbc secfh,y
 bvc :+
 eor #$80
: bpl :+
 lda secfl,y
 sta tfl
 lda secfh,y
 sta tfl+1
: lda seccl,y
 cmp tce
 lda secch,y
 sbc tce+1
 bvc :+
 eor #$80
: bpl me_o
 lda seccl,y
 sta tce
 lda secch,y
 sta tce+1
me_o: rts
me_use: and #$40
 beq me_o
 lda ln+11
 and #$3f
 cmp #$3f
 beq me_exit
 tay
 lda #1
 sta mst,y
 rts
me_exit: lda #SFX_SWEXIT
 sta sfxq
 jmp reset2
reset2: ldx #$ff
 txs
 lda #0
 ldx #7
: sta mst,x
 dex
 bpl :-
 sta using
 lda #GFXB
 sta b8
 sta $5114
 jsr heights
 jmp start
