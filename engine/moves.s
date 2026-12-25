; NDooM - doors and lifts on their way. In the bank of the view; run by walk.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
movers: lda ticks
 lsr
 lsr
 sta t0_
 ldx #NMOVE-1
@m: stx mv_
 lda mst,x
 beq @n
 cmp #2
 bcc @go
 beq @wait
 cmp #3
 bne @n
 ; back, but not on the player
 jsr clearof
 bcs :+
 lda #1
 sta mst,x
 bne @n
: lda mhl,x
 sta k1
 lda mhh,x
 sta k1+1
 jsr toward
 bcc @n
 lda #0
 sta mst,x
 beq @n
@go: lda mtl,x
 sta k1
 lda mth,x
 sta k1+1
 jsr toward
 bcc @n
 lda #2
 ldy mwait,x
 bne :+
 lda #4
: sta mst,x
 tya
 sta mwt,x
 jmp @n
@wait: lda mwt,x
 sec
 sbc t0_
 sta mwt,x
 bcs @n
 lda #3
 sta mst,x
@n: ldx mv_
 dex
 bpl @m
 rts
; carry clear when a door has the player near
clearof: lda mceil,x
 beq @far
 lda pxl
 sec
 sbc mcxl,x
 sta k1
 lda pxh
 sbc mcxh,x
 jsr @near
 bcs @far
 lda pyl
 sec
 sbc mcyl,x
 sta k1
 lda pyh
 sbc mcyh,x
@near: beq :+
 cmp #$ff
 bne @far
 lda k1
 eor #$ff
 jmp :++
: lda k1
: cmp #72
 rts
@far: sec
 rts
; moves the height of mover X toward k1; carry set when it is there
toward: lda mspd,x
 sta $5205
 lda ticks
 sta $5206
 lda $5206
 lsr
 sta k2+1
 lda $5205
 ror
 lsr k2+1
 ror
 sta k2
 ldy mvs,x
 lda mceil,x
 bne @c
 lda secfl,y
 sta q3
 lda secfh,y
 sta q3+1
 jsr @step
 lda q3
 sta secfl,y
 lda q3+1
 sta secfh,y
 rts
@c: lda seccl,y
 sta q3
 lda secch,y
 sta q3+1
 jsr @step
 lda q3
 sta seccl,y
 lda q3+1
 sta secch,y
 rts
@step: LESS q3,k1
 bcc @down
 ADD16 q3,k2
 LESS q3,k1
 bcc @there
 clc
 rts
@down: SUB16 q3,k2,q3
 LESS k1,q3
 bcc @there
 clc
 rts
@there: MOV16 k1,q3
 sec
 rts
; side of node X where the player is (sideq: where he would like to be): 0 right, 1 left
side: MOV16 pxl,qx
 MOV16 pyl,qy
sideq: lda NK,x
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
: asl              ; carry: y above the line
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
: asl              ; carry: x beyond the line
 lda #0
 rol
 eor #1
 eor t0_
 rts
@slant: stx nd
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
 jsr products
 asl
 lda #0
 rol
 eor #1
 ldx nd
 rts
