; NDooM - what a shot would meet. After view.s: its tables come first in this bank
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
.segment "COLS"
.assert <LT=0,error
; The things in front of the weapon, once the zones and the walls of the image are known: a column is open for a thing if the walls before it leave some of its lines.
; Run by main.s, with the bank of the things at $8000 and the one of the weapon at $6000. Ends at 2048 units, as in DOOM
aim: ldx #10
 lda #$ff
: sta aimn,x
 dex
 bpl :-
 lda tn
 sta t0_
 lda #0
 sta p1_
 sta ma
@t: dec t0_         ; from the farthest
 bmi @o
 ldy t0_
 ldx ord,y
 lda tth,x
 cmp #NPICK
 bcc @t
 cmp #NSHOOT
 bcs @t
 tay               ; the dead do not stop shots
 lda gone,y
 bne @t
 lda tzl,x
 cmp #<5041        ; 2048 / 104, 8.8
 lda tzh,x
 sbc #>5041
 bcs @t
 txa
 asl
 ora #>tr
 sta p1_+1         ; from 128 on, the first open line; in the next page, the last
 sta ma+1
 inc ma+1
 lda tx2,x
 cmp #AIMC+11
 bcc :+
 lda #AIMC+11
: sta t1_
 ldy tx1,x
 cpy #AIMC
 bcs @c
 ldy #AIMC
@c: cpy t1_
 bcs @t
 lda (ma),y
 cmp tl2,x
 bcc :+
 lda tl2,x
: sta t2_
 tya
 ora #128
 tay
 lda (p1_),y
 cmp tl1,x
 bcs :+
 lda tl1,x
: cmp t2_
 tya
 and #127
 tay
 bcs :+
 lda tth,x
 sta aimn-AIMC,y
: iny
 bne @c
@o: rts
; ---- before the things of an image, and the loop that draws them, which runs in RAM
tclear: lda #THRAM ; none so far
 sta b8
 sta $5114
 lda #0
 sta tn
 ldx #127
: sta sbuf,x
 sta cov,x
 dex
 bpl :-
 ldx #15
: sta tq,x
 dex
 bpl :-
 ldx #tlend-tlrom-1
: lda tlrom,x
 sta tloop,x
 dex
 bpl :-
 rts
tlrom:             ; X line, Y row, then the byte of the picture
.org tloop
tl_l:
tl_r: ldy tr,x
tl_s: lda $A000,y
 tay
 lda sbuf,x
tl_n: and TNM,y
tl_o: ora TOV,y
 sta sbuf,x
 lda cov,x
tl_m: ora TMV,y
 sta cov,x
 inx
tl_e: cpx #0
 bne tl_l
 rts
.reloc
tlend:
.assert tlend-tlrom<=$70,error
.code
