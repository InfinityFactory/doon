; NDooM - taking things, with the rules of DOOM, and the numbers of the panel. In the bank of the view; run by walk.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
PCX=$D100          ; tables of things.py: place / 32, place, sector, kind
PCY=$D180
PTXL=$D200
PTXH=$D280
PTYL=$D300
PTYH=$D380
PSC=$D400
PKD=$D480
gone=TV+$280       ; RAM of the things: bit 7 = taken
.assert gone+128<=$A000,error
PANRAM=5           ; RAM bank, at $8000: the squares of the panel that change, 4 pages, and 4 to make them in
.pushseg
.segment "LOW"
health: .res 1
armor: .res 1
armort: .res 1     ; 1 green, 2 blue
ammo: .res 4       ; bullets, shells, rockets, cells
owned: .res 1      ; bit 0 the shotgun, 1 chain gun, 2 rocket launcher, 3 plasma gun, 4 BFG: weapon - 1
glow: .res 1       ; frames of yellow left
back: .res 1       ; the colour of black
pand: .res 1       ; frames in which the panel is sent
panp: .res 1       ; its last page sent
fresh_: .res 1     ; not 0: the numbers have changed
.segment "GFX"
panel: .incbin "panel.bin"
.popseg
GL=panel+$4000     ; seen at $C000: ink low, ink high, red low, red high, 160 each; then the small ones
BGP=$C000+$800     ; the squares without numbers
.assert GL+$2D0<=$E000,error
newgame:
 lda #100
 sta health
 lda #50
 sta ammo
 lda #0
 sta armor
 sta armort
 sta ammo+1
 sta ammo+2
 sta ammo+3
 sta cellh
 sta owned
 sta hand
 lda #$ff
 sta want
 lda #THRAM
 sta b8
 sta $5114
 ldx #127
 lda #0
: sta gone,x
 dex
 bpl :-
 ldx #15
: sta tfrd,x
 dex
 bpl :-
 ldx #NM-1         ; what the dead leave is not there yet
: ldy mdrop,x
 bmi :+
 lda #$80
 sta gone,y
: dex
 bpl :--
; the numbers of the panel into their squares: made apart, four pages further, or the interrupt could send a square with its number missing
panel_: lda #PANRAM
 sta b8
 sta $5114
 lda #GFXB
 sta $5116
 ldx #0
 stx fresh_
: lda BGP,x
 sta $8400,x
 lda BGP+$100,x
 sta $8500,x
 lda BGP+$200,x
 sta $8600,x
 lda BGP+$300,x
 sta $8700,x
 inx
 bne :-
 ldx hand          ; of the weapon in the hand
 lda atype,x
 tax
 jsr amount
 lda #$84          ; large: page, first point
 sta p1_+1
 lda #2
 sta t5_
 jsr numb2
 lda health
 ldx #$85
 ldy #2
 jsr number
 lda armor
 ldx #$86
 ldy #0
 jsr number
 ldx #3            ; small: four lines of three
@s: stx t7_
 jsr amount
 ldx t7_
 lda smy,x
 sta t6_
 lda t2_
 bmi :+
 ldx #0            ; hundreds, tens, ones
 ldy #1
 jsr tiny
: lda t3_
 bmi :+
 ldx #0
 ldy #0
 jsr tiny
: lda t4_
 ldx #64
 ldy #1
 jsr tiny
 ldx t7_
 dex
 bpl @s
 ldx #4            ; the weapons he has: 3 to 7
@w: stx t7_
 lda abit,x
 and owned
 beq :+
 lda aline,x
 sta t6_
 txa
 clc
 adc #3
 ldy aplace,x
 pha
 tya
 tax
 pla
 ldy #0
 jsr tiny
: ldx t7_
 dex
 bpl @w
 ldx #0
@k: lda $8400,x
 sta $8000,x
 lda $8500,x
 sta $8100,x
 lda $8600,x
 sta $8200,x
 lda $8700,x
 sta $8300,x
 inx
 bne @k
 lda #2            ; six pages: all four for sure
 sta pand
 rts
smy: .byte 5,11,17,23
abit: .byte 1,2,4,8,16
aline: .byte 4,4,14,14,14 ; the squares of pixels.py
aplace: .byte 128,176,208,128,176
atype: .byte 0,1,0,2,3,3 ; what each weapon fires
amount: lda ammo,x ; ammunition X, as decimal. Cells go up to 300
 cpx #3
 bne decimal
 ldy cellh
 beq decimal
 clc               ; 256 + A = 200 + ...
 adc #56
 jsr decimal
 lda t2_
 bmi :+
 lda #1
 .byte $2c
: lda #0
 clc
 adc #2
 sta t2_
 rts
; A -> t2_ t3_ t4_, hundreds, tens and ones; minus: nothing there
decimal: ldx #$ff
 stx t2_
 stx t3_
 cmp #100
 bcc @tens
 inc t2_
: sbc #100
 inc t2_
 cmp #100
 bcs :-
 inc t3_           ; a zero in the middle is seen
@tens: cmp #10
 bcc @ones
 ldx t3_
 bpl :+
 inc t3_
: sbc #10
 inc t3_
 cmp #10
 bcs :-
@ones: sta t4_
 rts
; small number A from line t6_, at place X of the last page: Y = 0 in the right half of the square, 1 in the left one
tiny: asl
 asl
 asl
 sta t0_
 stx t1_
 sty t5_
 lda #6
 sta k2
@l: ldx t0_
 lda GL+640,x
 ldy t5_
 bne :+
 lsr
 lsr
 lsr
 lsr
: sta k2+1
 ldy t6_
 lda lines,y
 clc
 adc t1_
 tax
 lda $8700,x
 ora k2+1
 sta $8700,x
 lda $8708,x
 ora k2+1
 sta $8708,x
 inc t0_
 inc t6_
 dec k2
 bne @l
 lda t6_           ; the same line for the next one
 sec
 sbc #6
 sta t6_
 rts
; large number A in page X, from point Y
number: stx p1_+1
 sty t5_
 jsr decimal
numb2: lda #0
 sta p1_
 ldx #0
@d: stx t7_
 lda t2_,x
 bpl *+5
 jmp @n
 asl
 asl
 asl
 asl
 sta t0_           ; its first line in the tables
 lda t5_
 and #7
 tay
 lda shift,y
 sta t6_
 lda t5_
 lsr
 lsr
 lsr
 tay
 lda col48,y
 sta p1_
 ldx #3
@l: stx t1_
 ldy lines,x
 ldx t0_
 lda t6_
 sta $5206
 lda GL,x          ; ink: black
 sta $5205
 lda $5205
 sta k1
 lda $5206
 sta k1+1
 lda GL+160,x
 sta $5205
 lda $5205
 ora k1+1
 eor #$ff
 and (p1_),y
 sta (p1_),y
 tya
 clc
 adc #48
 tay
 lda k1
 eor #$ff
 and (p1_),y
 sta (p1_),y
 lda GL+320,x      ; and red over it
 sta $5205
 lda $5205
 sta k1
 lda $5206
 sta k1+1
 tya
 clc
 adc #8
 tay
 lda k1
 ora (p1_),y
 sta (p1_),y
 tya
 sec
 sbc #48
 tay
 lda GL+480,x
 sta $5205
 lda $5205
 ora k1+1
 ora (p1_),y
 sta (p1_),y
 inc t0_
 ldx t1_
 inx
 cpx #19
 bne @l
@n: lda t5_
 clc
 adc #10
 sta t5_
 ldx t7_
 inx
 cpx #3
 beq *+5
 jmp @d
 rts
shift: .byte 64,32,16,8,4,2,1
col48: .byte 0,48,96,144
lines: .repeat 32,I
 .byte (I>>3)*16+(I&7)
.endrepeat
; is something to be taken where the player is? After every step
grab: lda #THTB
 sta $5116
 lda pxl
 sta t0_
 lda pxh
 clc
 adc #>768
 jsr by32
 sta t2_
 lda pyl
 sta t0_
 lda pyh
 clc
 adc #>4864
 jsr by32
 sta t3_
 ldx #NPICK-1
@t: lda PCX,x
 sbc t2_           ; whatever the carry: a square more does no harm
 clc
 adc #3
 cmp #6
 bcs @n
 lda PCY,x
 sbc t3_
 clc
 adc #3
 cmp #6
 bcc @near
@n: dex
 bpl @t
 rts
@near: lda PTXL,x  ; closer than 20 + 16 on both sides
 sec
 sbc pxl
 tay
 lda PTXH,x
 sbc pxh
 jsr within
 bcs @n
 lda PTYL,x
 sec
 sbc pyl
 tay
 lda PTYH,x
 sbc pyh
 jsr within
 bcs @n
 ldy PSC,x         ; and from 8 under the feet to the head
 lda secfl,y
 sec
 sbc floorz
 sta t1_
 lda secfh,y
 sbc floorz+1
 tay
 lda t1_
 clc
 adc #8
 bcc :+
 iny
: cpy #0
 bne @n
 cmp #TALL+9
 bcs @n
 jsr got
 jmp @n
got: lda #THRAM    ; thing X is taken, if it is of use
 sta b8
 sta $5114
 lda gone,x
 bmi @no
 stx t4_
 jsr take
 ldx t4_
 bcc @no
 lda #$80
 sta gone,x
 sta fresh_
 lda #8
 sta glow
 sty sfxq
@no: rts
by32: ldy #5
: lsr
 ror t0_
 dey
 bne :-
 lda t0_
 rts
within: cmp #0     ; Y and A = a distance: carry clear when under 36
 beq :+
 cmp #$ff
 bne @far
 tya
 eor #$ff
 clc
 adc #1
 beq @far
 tay
: cpy #36
 rts
@far: sec
 rts
; carry set when it is taken; Y = its sound
take: ldy PKD,x
 lda kwhat,y
 beq @ammo
 cmp #2
 bcc @gun
 beq @health
 cmp #4
 bcc @bonus
 beq @helmet
 ldx kmuch,y       ; ---- an armour: only a better one
 cpx armor
 beq @no
 bcc @no
 stx armor
 ldx ktype,y
 stx armort
 bne @yes
@ammo: jsr load
 ldy #SFX_ITEM
 rts
@gun: jsr load
 ldx kgun,y
 lda abit-1,x
 and owned
 beq :+
 bcc @no
 bcs :++
: lda abit-1,x      ; a new weapon goes in the hand
 ora owned
 sta owned
 inx
 stx want
: ldy #SFX_WEAPON
 sec
 rts
@health: lda health
 cmp #100
 bcs @no
 adc kmuch,y
 cmp #100
 bcc :+
 lda #100
: sta health
 bne @yes
@bonus: lda health
 cmp #200
 bcs @yes
 inc health
 bne @yes
@helmet: lda armort
 bne :+
 inc armort
: lda armor
 cmp #200
 bcs @yes
 inc armor
@yes: ldy #SFX_ITEM
 sec
 rts
@no: clc
 rts
load: sty t1_
 ldx ktype,y  ; ammunition of kind X: carry clear when there is no room
 lda ammo,x
 bne @had
 cpx #3
 bne :+
 lda cellh
 bne @had
: ldy hand          ; there was none: its weapon goes in the hand, if the one there is empty or, but for bullets and rockets, a pistol
 lda atype,y
 tay
 lda ammo,y
 beq @dry
 lda hand
 bne @keep
 txa
 lsr
 bcc @keep
@dry: lda kweap,x   ; the best one for it
 tay
 lda abit-1,y
 and owned
 bne @takes
 cpx #0
 bne @keep
 ldy #0
@takes: iny
 sty want
@keep: ldy t1_
@had: cpx #3
 beq @cells
 lda ammo,x
 cmp kmax,x
 bcs @full
 adc kmuch,y
 cmp kmax,x
 bcc :+
 lda kmax,x
: sta ammo,x
 sec
 rts
@full: clc
 rts
@cells: lda cellh
 beq :+
 lda ammo+3
 cmp #<300
 bcs @full
: lda ammo+3
 clc
 adc kmuch,y
 sta ammo+3
 bcc :+
 inc cellh
: lda cellh
 beq :+
 lda ammo+3
 cmp #<300
 bcc :+
 lda #<300
 sta ammo+3
: sec
 rts
kmax: .byte 200,50,50
kweap: .byte 2,1,3,4 ; for each kind the weapon that takes it; bullets go to the pistol when there is no chain gun
; clip, box of bullets, shells, box of shells, shotgun, stimpack, medikit, potion, helmet, green armour, blue armour, clip and shotgun left by the dead, chain gun, launcher, rockets
kwhat: .byte 0,0,0,0,1,2,2,3,4,5,5,0,1,1,1,0
kmuch: .byte 10,50,4,20,8,10,25,1,1,100,200,5,4,20,2,5
ktype: .byte 0,0,1,1,1,0,0,0,0,1,2,0,1,0,2,2
kgun: .byte 0,0,0,0,1,0,0,0,0,0,0,0,1,2,3,0
