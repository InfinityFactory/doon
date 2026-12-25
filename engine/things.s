; NDooM - monsters and objects: drawn for four columns, before the walls (so that their squares get their palettes) and put over them after. A bank of its own, at $C000
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
TOV: .incbin "thinglut.bin",0,512
TNM: .incbin "thinglut.bin",512,512
TMV: .incbin "thinglut.bin",1024,512
CNT: .incbin "thinglut.bin",1536,256
REM: .incbin "thinglut.bin",1792,4096
TDK: .incbin "thinglut.bin",5888,512
dn=fr
di=stl
dc=sth
dend=sy
dhalf=lph
dtop=s0_
dbot=s9_
dp=rp              ; pointers: windows and lines, column of the picture
dw=gop
dq=epp
tdrawn: jsr tdraw
 jmp strips
toverd: jsr tover
strips: lda sb_    ; the strips again, and the palettes noted after them
 sta b8
 sta $5114
 rts
tdraw: lda #THRAM
 sta b8
 sta $5114
 lda tn
 beq @o
 sta dn
@t: dec dn          ; from the farthest
 bmi @done
 ldy dn
 ldx ord,y
 lda tx2,x
 cmp col
 beq @t
 bcc @t
 lda col
 clc
 adc #4
 sta dend
 lda tx1,x
 cmp dend
 bcs @t
 cmp col
 bcs :+
 lda col
: sta dc
 lda tx2,x
 cmp dend
 bcs :+
 sta dend
: stx di
 jsr thing
 jmp @t
@o: rts
@done: lda fine
 cmp #2
 beq @o
 ldx #15           ; a square with more than a quarter of its points takes the palette of the thing
@s: ldy tq,x
 beq @n
 stx dn
 txa
 asl
 asl
 asl
 tax
 lda #0
 clc
.repeat 8,L
 ldy cov+L,x
 adc CNT,y
.endrepeat
 ldx dn
 ldy tq,x
 cmp tleast-1,y
 bcc @n
 lda palpg-1,y
 sta pg,x
 lda pal64-1,y
 sta pq,x
@n: dex
 bpl @s
 rts
tleast: .byte 9,9,5,9   ; of 32 points. Blue on grey is seen with fewer, and its other colours are the ones of most walls
thing: lda tfb,x
 sta $5115
 txa
 asl
 ora #>tr
 sta tl_r+2
 sta dp+1
 sta dw+1
 inc dw+1
 lda #0
 sta dp
 sta dw
column_: ldx di
 lda tuh,x         ; its column and half
 ldy tm,x
 beq :+
 clc               ; mirrored: columns - 1 - it
 eor #$ff
 adc tw,x
: sta idx
 lda tul,x
 cpy #0
 beq :+
 eor #$ff
: asl
 lda #0
 rol
 sta dhalf
 lda tul,x
 clc
 adc tsl_,x
 sta tul,x
 lda tuh,x
 adc tsh_,x
 sta tuh,x
 lda dc
 tay
 lda (dw),y
 sta dbot
 beq @next
 tya
 ora #128
 tay
 lda (dp),y
 sta dtop
 lda #0            ; the rows of this column
 sta dq+1
 lda idx
 asl
 rol dq+1
 clc
 adc #4
 bcc :+
 inc dq+1
: clc
 adc tfl_,x
 sta dq
 lda dq+1
 adc tfh,x
 sta dq+1
 ldy #0
 lda (dq),y
 clc
 adc tfl_,x
 sta idx
 iny
 lda (dq),y
 adc tfh,x
 sta idx+1
 lda (idx),y       ; how many
 beq @next
 sta cq
 dey
 lda (idx),y       ; the first
 sta cy_
 clc
 adc #104
 tay
 lda (dw),y
 cmp dtop
 bcc :+
 sta dtop
: tya
 clc
 adc cq
 tay
 lda (dw),y
 cmp dbot
 bcs :+
 sta dbot
: lda dtop
 cmp dbot
 bcc @draw
@next: inc dc
 lda dc
 cmp dend
 beq :+
 jmp column_
: rts
@draw: lda idx
 clc
 adc #2
 bcc :+
 inc idx+1
: sec
 sbc cy_
 sta tl_s+1
 lda idx+1
 sbc #0
 sta tl_s+2
 lda dc            ; tables for the place of the column and the half
 and #3
 lsr
 ror
 ror
 sta tl_n+1
 sta tl_o+1
 sta tl_m+1
 lda dhalf
 clc
 adc #>TNM
 sta tl_n+2
 adc #>TMV->TNM
 sta tl_m+2
 lda #>TOV
 ldy tlt,x
 beq :+
 lda #>TDK
: clc
 adc dhalf
 sta tl_o+2
 lda dbot
 sta tl_e+1
 sec
 sbc #1
 lsr
 lsr
 lsr
 sta cq
 lda tp_,x
 tay
 iny
 lda dtop
 lsr
 lsr
 lsr
 tax
 tya
: sta tq,x
 inx
 cpx cq
 bcc :-
 beq :-
 ldx dtop
 jsr tloop
 jmp @next
tover: lda #THRAM          ; over the walls
 sta b8
 sta $5114
 lda tn
 bne :+
 rts
: lda #FOURB
 sta $5115
 ldx #15
tv_k: lda tq,x
 bne :+
 jmp tv_n
:
 stx dn
 sta cq            ; palette of the thing + 1
 lda #0
 sta tq,x
 txa
 asl
 asl
 asl
 sta dc
 lda qg,x
 beq tv_f
 lda #0            ; a square of one colour: its points first
 sta qg,x
 sta dw
 lda qf,x
 tay
 lda fine
 asl
 asl
 ora #$A0
 sta dw+1
 ldx dc
 lda (dw),y
 sta colbuf,x
 sta colbuf+4,x
 inc dw+1
 lda (dw),y
 sta colbuf+1,x
 sta colbuf+5,x
 inc dw+1
 lda (dw),y
 sta colbuf+2,x
 sta colbuf+6,x
 inc dw+1
 lda (dw),y
 sta colbuf+3,x
 sta colbuf+7,x
 ldx dn
tv_f: lda pq,x
 asl
 rol
 rol
 and #3
 sta dp
 ldx cq
 dex
 txa
 asl
 asl
 ora dp
 clc
 adc #>REM
 sta dp+1
 lda #0
 sta dp
 ldx dc
.repeat 8,L
.scope
 lda cov+L,x
 beq no
 sta cq
 eor #$ff
 and colbuf+L,x
 sta colbuf+L,x
 ldy sbuf+L,x
 lda (dp),y
 and cq
 ora colbuf+L,x
 sta colbuf+L,x
 lda #0
 sta cov+L,x
 sta sbuf+L,x
no:
.endscope
.endrepeat
 ldx dn
tv_n: dex
 bmi :+
 jmp tv_k
: rts
