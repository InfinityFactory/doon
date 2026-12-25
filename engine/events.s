; NDooM - what happened since the last image: the pictures of those that were hurt, what the dead leave, the blasts on the player. In the fixed bank
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
.pushseg
.segment "BLAST"
 .incbin "blast.bin"
.popseg
.include "lifec.inc"
minds: lda #MINDB  ; ---- the monsters, for the time gone by
 sta $5115
 jsr mind
 lda #GEOB
 sta $5115
 ldx pick
 bmi :+
 lda #THTB          ; what it is
 sta $5116
 jsr got
 lda fresh_
 beq :+
 jsr panel_
: rts
events: lda want   ; the weapon starts the level over
 bmi events
 lda #GUNRAM
 sta b3
 sta $5113
 lda #THRAM
 sta b8
 sta $5114
 lda shots         ; the monsters hear them
 cmp wshot
 beq :+
 sta wshot
 lda #1
 sta wnew
: ldx #NW-1
: lda lhp,x
 sta whp,x
 dex
 bpl :-
 ldx #NM-1
@t: lda lfr,x
 sta tfrd,x
 lda lst,x
 cmp #S_DIE
 bcc @n
 lda gone+NPICK,x  ; bit 0: shots go through
 ora #1
 ldy lgo,x
 beq :+
 lda #$80
: sta gone+NPICK,x
 lda ldrop,x       ; the interrupt sets this once in a life
 beq @n
 lda #0
 sta ldrop,x
 ldy mdrop,x
 bmi @n
 sta gone,y
@n: dex
 bpl @t
 ldx #NM-1
@b: lda lblast,x
 beq :+
 lda #0
 sta lblast,x
 jsr blast
 lda #1
 sta b3
 sta $5113
 lda #MINDB
 sta $5115
 jsr burst
 lda #GUNRAM
 sta b3
 sta $5113
: dex
 bpl @b
 lda #1
 sta b3
 sta $5113
 rts
blast: lda health  ; ---- barrel X on the player: how much is in a table, for squares of 8 units
 beq @o
 lda pxl
 sec
 sbc mbxl,x
 sta t0_
 lda pxh
 sbc mbxh,x
 jsr cell
 bcs @o
 sta t2_
 lda pyl
 sec
 sbc mbyl,x
 sta t0_
 lda pyh
 sbc mbyh,x
 jsr cell
 bcs @o
 sta $5205
 lda #36
 sta $5206
 lda $5205
 clc
 adc t2_
 sta p1_
 lda $5206
 adc #0
 sta p1_+1
 lda p1_
 clc
 adc mbbl,x
 sta p1_
 lda p1_+1
 adc mbbh,x
 sta p1_+1
 lda #BLASTB
 sta b8
 sta $5114
 ldy #0
 lda (p1_),y
 tay
 lda #THRAM
 sta b8
 sta $5114
 tya
 bne wound
@o: rts
cell: cmp #2       ; A and t0_, units -> A = square; carry when it is outside
 bcs @o
 lsr
 ror t0_
 lsr t0_
 lsr t0_
 lda t0_
 cmp #36
@o: rts
wound: sta t0_     ; ---- the player loses A points: the armour takes a third, the blue one half
 lda armort
 beq @h
 lsr
 lda t0_
 bcc @half
 ldy #$ff
 sec
: iny
 sbc #3
 bcs :-
 tya
 bcc :+
@half: lsr
: cmp armor
 bcc :+
 lda #0            ; worn out
 sta armort
 lda armor
: sta t1_
 lda armor
 sec
 sbc t1_
 sta armor
 lda t0_
 sec
 sbc t1_
 sta t0_
@h: ldy #SFX_PAIN
 lda health
 sec
 sbc t0_
 beq :+
 bcs :++
: lda #0
 ldy #SFX_DEAD
: sta health
 sty sfxq
 lda #$90          ; red for some frames
 sta glow
 sta fresh_
 rts
