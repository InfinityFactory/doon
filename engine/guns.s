; DooN - the weapon in the hand: from the pistol to the BFG, with the times and the rules of DOOM. `gun` runs once a frame from the interrupt,
; so that it does not wait for the images; what it keeps is in a RAM bank of its own. A fires, SELECT changes weapon when it is let go, START with SELECT
; held gives all of them (IDKFA). What rockets, plasma and BFG throw is only put in a list here: it flies in mind.s
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
GUNRAM=6           ; RAM bank, at $6000
DOWN=64            ; lines the weapon goes down when it is changed, and how fast
SINK=4
.pushseg
.segment "LOW"
hand: .res 1       ; the weapon: 0 pistol, 1 shotgun, 2 chain gun, 3 rocket launcher, 4 plasma gun, 5 BFG
want: .res 1       ; for the interrupt: weapon to take + 1; minus: begin again
.popseg
gst=$6000          ; state, tics left in it (35 a second), part of a tic
gtm=$6001
gac=$6002
gy=$6003           ; how far down the weapon is
gpic=$6004         ; the picture in the sprites, and how far down
gpy=$6005
gnext=$6006        ; weapon to change to + 1
gtrig=$6007        ; A is held since it was pressed to fire
gold=$6008         ; the buttons of the last frame
gmore=$6009        ; not 0: one shot after the other, the pistol is not precise
grn=$600A          ; random, 16 bits
goff=$600C
gt=$600D
gsel=$600E         ; SELECT is held, and START has not been pressed with it
shots=$6010        ; shots fired so far, bullets of the last one, and what each hit: a thing of the level, 255 a wall or nothing
shotn=$6011
shotat=$6012
aimb=$6040         ; for the 11 columns in the middle of the two images: the thing that a bullet meets
aimn=$6060         ; the same, of the image being drawn
lst=$6080          ; those that can be hit: state, tics left in it (0 for good), points, picture
ltm=$6090
lhp=$60A0
lfr=$60B0
ldrop=$60C0        ; for events.s: just died, just burst on the player, gone
lblast=$60D0
lgo=$60E0
lhit=$6020
qk=$602C           ; the shots that fly, a ring of 4: kind (1 rocket, 2 plasma, 3 BFG), how many, when, at whom
qm=$6030
qa=$6034
qt=$6038
qw=$603C           ; how many put in, and taken out by events.s
qr=$603D
gclk=$603E         ; tics
AIMC=47            ; the first of them: 5.6 degrees on each side, as far as a bullet strays
S_READY=0
S_LOWER=1
S_RAISE=2
S_PISTOL=3
S_SHOTG=7
S_CHAIN=17
S_LAUNCH=20
S_PLASMA=27
S_BFG=30
.include "guns.inc"
spic: .byte 0,0,0, GP_PISTOL,GP_PISTOLF,GP_PISTOLC,GP_PISTOLB, GP_SHOTG,GP_SHOTGF,GP_SHOTGG,GP_SHOTGB,GP_SHOTGC,GP_SHOTGD,GP_SHOTGC,GP_SHOTGB,GP_SHOTG,GP_SHOTG
 .byte GP_CHAINF,GP_CHAING,GP_CHAIN, GP_LAUNCHF,GP_LAUNCHG,GP_LAUNCHH,GP_LAUNCHH,GP_LAUNCHI,GP_LAUNCHB,GP_LAUNCHB
 .byte GP_PLASMAF,GP_PLASMAG,GP_PLASMAB, GP_BFG,GP_BFGF,GP_BFGF,GP_BFGG,GP_BFGB,GP_BFGB
stim: .byte 1,1,1, 4,6,4,5, 3,4,3,5,5,4,5,5,3,7, 4,4,1, 3,4,1,3,4,5,1, 3,3,20, 20,10,1,6,3,20
snxt: .byte 0,1,2, 4,5,6,0, 8,9,10,11,12,13,14,15,16,0, 18,19,0, 21,22,23,24,25,26,0, 29,29,0, 31,32,33,34,35,0
.assert snxt-stim=36&&sact-snxt=36&&stim-spic=36,error
sact: .byte 1,2,3, 0,4,0,6, 0,5,0,0,0,0,0,0,0,6, 7,7,6, 0,0,0,8,0,0,6, 9,9,6, 10,0,11,0,0,6      ; what is done when it begins
.define ACTS g_none-1,g_ready-1,g_lower-1,g_raise-1,g_pistol-1,g_shotg-1,g_again-1,g_chain-1,g_rocket-1,g_plasma-1,g_hum-1,g_bfg-1
actl: .lobytes ACTS
acth: .hibytes ACTS
hpic: .byte GP_PISTOL,GP_SHOTG,GP_CHAIN,GP_LAUNCH,GP_PLASMA,GP_BFG
hatk: .byte S_PISTOL,S_SHOTG,S_CHAIN,S_LAUNCH,S_PLASMA,S_BFG
gtype: .byte 0,1,0,2,3,3 ; what it fires, its bit in owned, and the order to look for another when it is empty
gbit: .byte 0,1,2,4,8,16
gbest: .byte 4,2,1,0,3,5
gmid: .byte 0,<-1,1,<-2,2,<-3,3,<-4,4,<-5,5 ; from the middle to the sides
spread: .repeat 256,I   ; difference of two random numbers -> columns
 .byte (I*20+500)/1000
.endrepeat
gun: lda want
 beq @on
 bmi @new
 sta gnext
 bpl @clear
@new: ldx #0
 txa
: sta $6000,x
 inx
 bne :-
 sta hand
 lda #$ff
 sta gpic
 ldx #$3f
: sta aimb,x
 dex
 bpl :-
 lda #$5A
 sta grn
 jsr lives
 lda #DOWN
 sta gy
 lda #S_RAISE
 sta gst
 lda #1
 sta gtm
 jsr tiles_
 lda pad           ; a button already down does not count
 sta gold
@clear: lda #0
 sta want
@on: lda gold       ; ---- the buttons: Y = those that have just gone down
 eor #$ff
 and pad
 tay
 bpl :+            ; A fires
 lda #1
 sta gtrig
: tya
 and #$20
 beq :+
 sta gsel
: lda pad           ; SELECT: the next weapon when it is let go, so that with START, which gives them all, it does not change it too
 and #$20
 bne :+
 ldx gsel
 beq @held
 sta gsel
 bne @change       ; always: X was not 0
: tya
 and #$10
 beq @held
@all: lda #0
 sta gsel
 lda health
 beq @held
 lda #HAVE
 sta owned
 ldx #2
: lda kmax_,x
 sta ammo,x
 dex
 bpl :-
 lda #<300
 sta ammo+3
 lda #>300
 sta cellh
 lda #200
 sta armor
 lda #2
 sta armort
 sta fresh_
 lda #SFX_WEAPON
 sta sfxq
 bne @held
@change: lda gnext
 bne @held
 ldx hand          ; the next one he has: there is always a pistol
: inx
 cpx #6
 bcc :+
 ldx #0
 beq :++
: lda gbit,x
 and owned
 beq :--
: cpx hand
 beq @held
 inx
 stx gnext
@held: lda pad
 sta gold
 and #$80
 bne :+
 sta gtrig
: lda gac           ; ---- 35 tics in 60 frames
 clc
 adc #35
 cmp #60
 bcc :+
 sbc #60
 sta gac
 jsr tic
 jsr life
 jmp @show
: sta gac
@show: ldx gst       ; ---- the sprites, when something has changed
 cpx #S_PISTOL
 bcs :+
 ldx hand
 lda hpic,x
 bpl :++
: lda spic,x
: cmp gpic
 bne @draw
 ldy gy
 cpy gpy
 bne @draw
 rts
@draw: sta gpic
 tax
 lda gy
 sta gpy
 lda 0             ; as sound does
 pha
 lda 1
 pha
 lda gpl,x
 sta 0
 lda gph,x
 sta 1
 lda gpn,x
 sta gt
 lda gpk,x
 jsr gsprites
 tya
 beq @full
@rest: lda #$F8
 sta $200,y
 iny
 iny
 iny
 iny
 bne @rest
@full: pla
 sta 1
 pla
 sta 0
 lda pand          ; sprites are copied in the frames that send something
 bne :+
 inc pand
: rts
tic: inc gclk
 dec gtm
 bne g_none
 ldx gst
 lda snxt,x
enter: sta gst
 tax
 lda stim,x
 sta gtm
 ldy sact,x
 lda acth,y
 pha
 lda actl,y
 pha
g_none: rts
g_ready: lda health ; dead: down for good
 beq tolower
 ldx gnext
 beq @fire
 dex
 cpx hand
 bne tolower
 lda #0            ; it is the one in the hand
 sta gnext
@fire: lda gtrig
 beq g_none
fire: lda health
 beq g_none
 ldx hand
 jsr enough
 bcc empty
 cpx #4            ; the plasma has two flames
 bne :+
 jsr random
 ldx #4
 and #1
: clc               ; 0 for the others: see below
 cpx #4
 beq :+
 lda #0
: clc
 adc hatk,x
 jmp enter
empty: ldy #0      ; nothing left: the best of the others that has something
: ldx gbest,y
 cpx hand
 beq :+
 lda gbit,x
 beq :++
 and owned
 bne :++
: iny
 cpy #6
 bne :--
 rts
: jsr enough
 bcc :--
 inx
 stx gnext
tolower: lda #S_LOWER
 bne enter
g_again: lda gnext
 bne @no
 lda gtrig
 beq @no
 sta gmore
 bne fire
@no: lda #0
 sta gmore
 ldx hand
 jsr enough
 bcc empty
 rts
enough: lda gtype,x ; has weapon X what it takes? carry set: yes. Keeps X and Y
 stx gt
 tax
 lda ammo,x
 cpx #3
 bne :+
 ldx cellh
 bne @y
: ldx gt
 cpx #5
 bne :+
 cmp #40
 rts
: cmp #1
 rts
@y: ldx gt
 sec
 rts
tiles_: lda hand   ; its colours
 asl
 asl
 asl
 asl
 tax
 ldy #0
: lda gpals+1,x
 sta gpal,y
 inx
 iny
 cpy #15
 bne :-
 ldx hand   ; its tiles, if they are not there already: pistol and shotgun go together
 cpx #2
 bcs :+
 ldx #0
: cpx gset
 beq :+
 stx gset
 lda ggb,x
 sta gldb
 lda ggp,x
 sta glds
 lda ggn,x
 sta gld
: rts
g_lower: lda gy
 clc
 adc #SINK
 sta gy
 cmp #DOWN
 bcc g_out
 lda health
 bne :+
 lda #DOWN
 sta gy
 rts
: ldx gnext
 dex
 stx hand
 jsr tiles_
 lda #0
 sta gnext
 sta gmore
 lda #1
 sta fresh_        ; the panel shows its ammunition
 lda #S_RAISE
 jmp enter
g_raise: lda gld   ; its tiles are on their way
 bne g_out
 lda gy
 sec
 sbc #SINK
 sta gy
 bne :+
 lda #S_READY
 jmp enter
:
g_out: rts
kmax_: .byte 200,50,50
g_hum: lda #SFX_BFG
 sta sfxq
 rts
g_bfg: lda ammo+3
 sec
 sbc #40
 sta ammo+3
 bcs :+
 dec cellh
: ldy #3
 bne throw
g_rocket: lda #SFX_ROCKET
 sta sfxq
 dec ammo+2
 ldy #1
 bne throw
g_plasma: lda #SFX_PLASMA
 sta sfxq
 lda ammo+3
 bne :+
 dec cellh
: dec ammo+3
 ldy #2
throw: sty gt       ; ---- a shot of kind Y in the list: at whom? What is nearest to the middle, as DOOM does
 lda #1
 sta fresh_
 inc shots
 jsr middle
 ldy #0
: lda gmid,y
 clc
 adc goff
 tax
 lda aimb,x
 cmp #255
 bne :+
 iny
 cpy #11
 bne :-
: pha
 lda qw
 sec
 sbc qr
 beq @new
 cmp #4
 beq @join
 lda gt            ; plasma close to the last one goes with it
 cmp #2
 bne @new
 ldx qw
 dex
 txa
 and #3
 tax
 lda qk,x
 cmp #2
 bne @new
 lda gclk
 sec
 sbc qa,x
 cmp #12
 bcs @new
@join: ldx qw
 dex
 txa
 and #3
 tax
 inc qm,x
 pla
 rts
@new: lda qw
 and #3
 tax
 pla
 sta qt,x
 lda gt
 sta qk,x
 lda gclk
 sta qa,x
 lda #1
 sta qm,x
 inc qw
 rts
g_chain: lda ammo
 beq g_mid
g_pistol: lda #SFX_PISTOL
 sta sfxq
 ldx #1
 bne shoot
g_shotg: lda #SFX_SHOTGUN
 sta sfxq
 stx gmore         ; never precise
 ldx #7
shoot: stx shotn     ; ---- X bullets: what does each one meet, in the image that is on the screen?
 ldx hand
 lda gtype,x
 tax
 dec ammo,x
 lda #1
 sta fresh_
 inc shots
 jsr middle
 jmp aimed
g_mid: rts
middle: lda half   ; goff = the middle of its columns
 ldx flag
 beq :+            ; the last one is still on its way
 eor #1
: lsr
 ror
 ror
 ror
 lsr               ; 0 or 16
 clc
 adc #5
 sta goff
 rts
aimed: ldy #0
@b: ldx #0
 lda gmore
 beq @mid
 jsr random
 sta gt
 jsr random
 sec
 sbc gt
 bcs @right
 eor #$ff
 adc #1
 tax
 lda goff
 sec
 sbc spread,x
 tax
 jmp @at
@right: tax
@mid: lda goff
 clc
 adc spread,x
 tax
@at: lda aimb,x
 sta shotat,y
 jsr bullet
 iny
 cpy shotn
 bne @b
 rts
random: ldx #8
 lda grn
: asl
 rol grn+1
 bcc :+
 eor #$2d
: dex
 bne :--
 sta grn
 rts
gpals: .include "gunpal.inc"
.include "life.s"
