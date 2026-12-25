; NDooM - a strip of floor with its picture. In RAM with the code that draws: it writes its own numbers. Used by main.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
; strip rp, lines s0_ to s9_, ph = 4 * column -> carry set: all drawn. Clear: the lines from s0_ to s9_, too far away, are left
.macro PUTALL n
.repeat 4,K
 sta .ident(.sprintf("fa%d%d",n,K))+1
.endrepeat
.endmacro
floorstrip: ldy #4
 lda (rp),y
 bne :+
 clc
 rts
: ldx #3
: cmp fkey,x
 beq @have
 dex
 bpl :-
 jsr fheight
@have: lda s9_
 cmp fmin,x
 beq :+
 bcs @some
: clc
 rts
@some: ldy fdl,x      ; ---- where the distances are, less 64
 sty fl0+1
 sty fl1+1
 sty fl2+1
 sty fl3+1
 ldy fdh,x
 sty fl0+2
 sty fl1+2
 sty fl2+2
 sty fl3+2
 lda s0_
 cmp fmin,x
 bcs :+
 lda fmin,x
: sta sy
 ldy #2            ; ---- the picture
 lda (rp),y
 tax
 lda sflat,x
 clc
 adc #FLATB
 sta b8
 sta $5114
 lda ph
 cmp fcol
 beq @ready
 sta fcol          ; ---- a new column: its direction
 lsr
 lsr
 tax
 lda fum,x
 PUTALL 1
 lda fvm,x
 PUTALL 2
 lda fvs,x
 PUTALL 4
 and #2
 sta idx
 lda fus,x
 PUTALL 3
 and #1
 tay
 ora idx
 tax
 lda fbu,y
 PUTALL 5
 lda fbv,x
 PUTALL 6
@ready:
 lda s9_
 PUTALL 7
 sta fa74+1
 sta fa76+1
 lda ph
 ora lgt
 sta ltn
 lda ph
 ora lgt+1
 sta ltn+1
 ldx sy
 jsr fcell
 txa
 and #3
 tay
 lda fel,y
 sta gop
 lda feh,y
 sta gop+1
 clc
 jsr @go
 lda sb_
 sta b8
 sta $5114
 lda sy
 cmp s0_
 beq @all
 sta s9_
 clc
 rts
@all: sec
 rts
@go: jmp (gop)
fdl: .repeat 4,I
 .byte <(fdist-64+I*64)
.endrepeat
fdh: .repeat 4,I
 .byte >(fdist-64+I*64)
.endrepeat
.macro SHORT K,to          ; the line under it, with the same point
.local more
 lda (lp0+K*2),y
 ora colbuf,x
 sta colbuf,x
 inx
.ident(.sprintf("fa7%d",K+3)): cpx #0
 bne more
 rts
more: jmp to
.endmacro
fltop: txa
 and #7
 bne fl0
 txa               ; a new square: its palette
 lsr
 lsr
 lsr
 tay
 lda pg,y
 cpy #10
 bcs :+
 ora ltn+1
 bne :++
: ora ltn
: sta lp0+1
 sta lp0+3
 sta lp0+5
 sta lp0+7
 clc
.repeat 4,K
.ident(.sprintf("fl%d",K)): ldy $ffff,x ; distance of this line
.ident(.sprintf("fa1%d",K)): lda #0
 sta $5205
 sty $5206
 lda $5206
.ident(.sprintf("fa3%d",K)): eor #0
.ident(.sprintf("fa5%d",K)): adc #0
 tay               ; the columns come eight times over
.ident(.sprintf("fa2%d",K)): lda #0
 sta $5205
 lda $5206
.ident(.sprintf("fa4%d",K)): eor #0
.ident(.sprintf("fa6%d",K)): adc #0
 and #31
 ora #$80
 sta tx+1
 lda (tx),y
 tay
 lda (lp0+K*2),y
 ora colbuf,x
 sta colbuf,x
 inx
.ident(.sprintf("fa7%d",K)): cpx #0
.if K=0
flj0: bne fl1
 rts
flh0a: SHORT 1,fl2
.elseif K=2
flj2: bne fl3
 rts
flh2a: SHORT 3,fltop
.else
 bne *+3
 rts
.endif
.endrepeat
 jmp fltop
