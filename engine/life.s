; NDooM - lives of the monsters and the barrels: hurt by shots and blasts, they go through the pictures of DOOM with its times. In the bank of the weapon and with
; its RAM, run by it 35 times a second. The rest of the engine learns of it before each image, from events.s. Tables from tools/things.py
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
lx=$60F0
hx=$60F1
lh=$60F2
lk=$60F3
lt=$60F4
ly_=$60F5
.include "lifeg.inc"
lives: ldx #NM-1   ; ---- a new level
: ldy mkind,x
 lda khp,y
 sta lhp,x
 dex
 bpl :-
 rts
life: ldx #NM-1    ; ---- one tic
@t: ldy lhit,x      ; the blast of a barrel, from mind.s
 beq :+
 lda #0
 sta lhit,x
 tya
 jsr hurt
: lda ltm,x
 beq @n
 dec ltm,x
 bne @n
 ldy lst,x
 lda lsn,y
 jsr become
@n: dex
 bpl @t
 rts
become: sta lst,x  ; thing X goes to state A
 tay
 lda lsf,y
 sta lfr,x
 lda lsm,y
 sta ltm,x
 lda lsa,y
 beq @o
 cmp #2
 bcc @pain
 beq @scream
 cmp #4
 bcc @slop
 beq @blast
 inc lgo,x         ; nothing is left of it
@o: rts
@pain: lda #SFX_HURT
 bne @snd
@slop: lda #SFX_SLOP
@snd: sta sfxq
 rts
@scream: lda mkind,x
 cmp #2
 beq @imp
 bcs @bang
 stx lx
 jsr random
 ldx lx
 and #1
 clc
 adc #SFX_DIE1
 bne @snd
@imp: lda #SFX_DIEIMP
 bne @snd
@bang: lda #SFX_BANG
 bne @snd
@blast: inc lblast,x   ; the player feels it before the next image
 txa
 pha
 lda mbrow,x
 clc
 adc #NM-1
 sta lk
 lda #NM-1
 sta lt
@b: ldy lk
 lda mblast,y
 beq :+
 ldx lt
 jsr hurt
: dec lk
 dec lt
 bpl @b
 pla
 tax
g_o: rts
hurt: sta lh       ; ---- thing X takes A points
 lda lst,x
 cmp #S_DIE        ; already dying
 bcs g_o
 lda lhp,x
 sec
 sbc lh
 sta lhp,x
 beq @die
 bmi @die
 stx hx
 jsr random
 ldx hx
 ldy mkind,x
 cmp kchance,y
 bcs g_o
 lda khurt,y
 jmp become
@die: inc ldrop,x
 ldy mkind,x
 clc               ; to pieces, when it is hurt by more than twice what it had
 adc khp,y
 bmi :+
 lda kdie,y
 bne :++
: lda kburst,y
: jsr become
 stx hx
 jsr random
 ldx hx
 and #3
 sta lh
 lda ltm,x         ; they do not all fall together
 sec
 sbc lh
 beq :+
 bcs :++
: lda #1
: sta ltm,x
 rts
bullet: sec        ; ---- a bullet meets thing A of the level: 5, 10 or 15 points
 sbc #NPICK
 cmp #NM
 bcs g_o
 sta lt
 sty ly_
 jsr random
 ldx #5
 cmp #86
 bcc :+
 ldx #10
 cmp #171
 bcc :+
 ldx #15
: txa
 ldx lt
 jsr hurt
 ldy ly_
 rts
