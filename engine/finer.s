; NDooM - images with pixels one wide, the odd pixels: added to the tiles that have the even ones. A bank of its own; run by main.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
flatg: .incbin "tilef.bin"
down: .repeat 256,B            ; the second plane, for the odd pixels
 .byte (B&$AA)/2
.endrepeat
pright: PLACES
.repeat 16,K
.scope
 ldy #K*16
 lda qg+K
 beq norm
 ldx qf+K
 jsr rsquare
 lda #0
 sta qg+K
 jmp out
norm:
.repeat 8,L
 ldx colbuf+K*8+L
 txa
 and #$55
 ora (gop),y
 sta (gop),y
 lda down,x
 ora (rp),y
 sta (rp),y
.if L<7
 iny
.endif
.endrepeat
 CLEAN K
out:
.endscope
.endrepeat
 rts
rsquare:
.repeat 4,L
.repeat 2,P
 lda flatg+L*512+P*256,x
 and #$55
 sta sy
.if P=0
 ora (gop),y
 sta (gop),y
 lda (epp),y
 and #$AA
 ora sy
 sta (epp),y
.else
 ora (rp),y
 sta (rp),y
 lda (rps),y
 and #$AA
 ora sy
 sta (rps),y
.endif
.endrepeat
 iny
.endrepeat
 rts
