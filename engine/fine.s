; NDooM - images with pixels one wide: the bytes of four columns fill the even pixels of a column of tiles, then the odd ones. Run by main.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
flatf: .incbin "tilef.bin"       ; line 0-3 x plane 0-1, 256 each
.macro PLACES             ; four places in the tile: 0, 4, 8, 12
 lda col2
 clc
 adc #>tiles
 sta gop+1
 sta epp+1
 sta rp+1
 sta rps+1
 ldx #0
 stx gop
 ldx #4
 stx epp
 ldx #8
 stx rp
 ldx #12
 stx rps
.endmacro
.macro CLEAN K
 lda #0
.repeat 8,L
 sta colbuf+K*8+L
.endrepeat
.endmacro
up: .repeat 256,B            ; the first plane, for the even pixels
 .byte (B&$55)*2
.endrepeat
pleft: PLACES
.repeat 16,K
.scope
 ldy #K*16
 lda qg+K
 beq norm
 ldx qf+K
 jsr lsquare
 lda #0
 sta qg+K
 jmp out
norm:
.repeat 8,L
 ldx colbuf+K*8+L
 lda up,x
 sta (gop),y
 txa
 and #$AA
 sta (rp),y
.if L<7
 iny
.endif
.endrepeat
 CLEAN K
out:
.endscope
.endrepeat
 ldy #0            ; the palettes of the squares, noted until the image is complete: 13 columns in each bank of the strips
 ldx col2
 cpx #16
 bcc :+
 iny
: sty cq
 txa
 cmp #13
 bcc :+
 sbc #13
: tax
.repeat 16,K
 lda pq+K
 ora cq
 sta notes+K*13,x
.endrepeat
 rts
lsquare:
.repeat 4,L
 lda flatf+L*512,x
 and #$AA
 sta (gop),y
 sta (epp),y
 lda flatf+L*512+256,x
 and #$AA
 sta (rp),y
 sta (rps),y
 iny
.endrepeat
 rts
finish: lda flag       ; the image is complete: when the last one is all on the screen, this one can go
 bne finish
 lda #GUNRAM       ; what the weapon has in front goes with the image
 sta b3
 sta $5113
 lda half
 eor #1
 asl
 asl
 asl
 asl
 tay
 ldx #0
: lda aimn,x
 sta aimb,y
 iny
 inx
 cpx #11
 bne :-
 lda #1
 sta b3
 sta $5113
 lda half
 eor #1
 sta half
 asl
 sta cq
 ldy #0
 lda #2
 jsr @bank
 lda #3
@bank: sta b8
 sta $5114
 ldx #0
:
.repeat 16,K
 lda notes+K*13,x
 ora cq
 sta newex+K*26,y
.endrepeat
 iny
 inx
 cpx #13
 beq :+
 jmp :-
: rts
again2: ldx col
 lda cbank,x
 sta b8
 sta $5114
 lda col2
 cmp #13
 bcc :+
 sbc #13
: tax
.repeat 16,K
 lda notes+K*13,x
 and #$C0
 sta pq+K
 asl
 rol
 rol
 tay
 lda palpg,y
 sta pg+K
.endrepeat
 rts
; ---- floors: how their pictures go by, from sine and cosine. 8.7 with sign, 181 = 1
.macro TIMES m,s,by,shift,to
.local plus
 lda m
 sta $5205
 lda #by
 sta $5206
 lda $5205
 sta to
 lda $5206
.repeat shift
 lsr
 ror to
.endrepeat
 sta to+1
 bit s
 bpl plus
 sec
 lda #0
 sbc to
 sta to
 lda #0
 sbc to+1
 sta to+1
plus:
.endmacro
.macro QUARTER v           ; gop = v * 1/4, or 3/4 for the right halves
.local out
 lda v+1
 cmp #$80
 ror
 sta gop+1
 lda v
 ror
 sta gop
 lda gop+1
 cmp #$80
 ror gop+1
 ror gop
 lda fine
 lsr
 bcs out
 lda v
 sec
 sbc gop
 sta gop
 lda v+1
 sbc gop+1
 sta gop+1
out:
.endmacro
dirs: ldx #3
 lda #0
 sta fnext
: sta fkey,x
 dex
 bpl :-
 TIMES sinm,sins,223,7,su
 TIMES cosm,coss,223,7,sv
 TIMES sinm,sins,181,1,fum
 TIMES cosm,coss,181,1,fvm
 QUARTER su        ; fu = cos - sin + a part of a step
 lda fvm
 sec
 sbc fum
 sta fu
 lda fvm+1
 sbc fum+1
 sta fu+1
 lda fu
 clc
 adc gop
 sta fu
 lda fu+1
 adc gop+1
 sta fu+1
 QUARTER sv        ; fv = - sin - cos + a part of a step
 lda gop
 sec
 sbc fum
 sta fv
 lda gop+1
 sbc fum+1
 sta fv+1
 lda fv
 sec
 sbc fvm
 sta fv
 lda fv+1
 sbc fvm+1
 sta fv+1
 ; ---- the place of the player, so that the carry of each sum of a floor is always the same
 lda pxl
 lsr
 pha
 and #31
 sta fbu
 pla
 clc
 adc #1
 ora #$E0
 sta fbu+1
 lda #0
 sec
 sbc pyl
 lsr
 sta gop
 and #31
 sta fbv
 ldx gop
 inx
 txa
 ora #$E0
 sta fbv+2
 ldx gop
 txa
 ora #$E0
 sta fbv+3
 dex
 txa
 and #31
 sta fbv+1
 rts
.macro SIZE v,step,m,s
.local plus,out
 lda v+1
 bpl plus
 sec
 lda #0
 sbc v
 sta gop
 lda #0
 sbc v+1
 asl gop
 rol
 sta m,x
 lda #$ff
 bne out
plus: lda v
 asl
 lda v+1
 rol
 sta m,x
 lda #0
out: sta s,x
 lda v
 clc
 adc step
 sta v
 lda v+1
 adc step+1
 sta v+1
.endmacro
dirs4: ldx #$ff
 stx fcol
 inx
: SIZE fu,su,fum,fus
 SIZE fv,sv,fvm,fvs
 inx
 cpx #4
 bcs :+
 jmp :-
: rts
