; Music and sound effects. Data from tools/sound.py. Uses only the four channels of every NES.
; soundon starts it; sound runs once a frame, from the interrupt; to play an effect put its number (SFX_...) in sfxq.
; The bank must be at its place in $8000-$9FFF. Everything is kept in LOW; bytes 0 and 1 of the zero page are given back as they were.
; Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
.pushseg
.segment "LOW"
sfxq: .res 1       ; effect to start
fxb: .res 4
muson: .res 1      ; 0: no music
sndv:
mbar: .res 1
mrow: .res 1
mtk: .res 1        ; frames to the next row, and its fraction
mfr: .res 1
note: .res 2       ; the two guitars: note, frames since it began, let go, last high byte written
age: .res 2
rel: .res 2
hib: .res 2
bass: .res 1
nsd: .res 1        ; place in the noise drums, in the triangle drums
tsd: .res 1
fxp: .res 2        ; effect: address of the next step, 0 in the high byte = none
fxt: .res 1        ; its second frame
fxn: .res 1        ; its noise: loudness, tone
fxm: .res 1
prl: .res 1
prh: .res 1
.ifdef NMOVE
wst: .res NMOVE    ; doors and lifts: state as last seen, and images still to wait before the sound of coming back
wpd: .res NMOVE
wdn: .res 1
.endif
sndz:
.popseg
soundon:
 ldx #sndz-sfxq-1
 lda #0
: sta sfxq,x
 dex
 bpl :-
 lda #$0f
 sta $4015
 lda #8            ; no sweeps
 sta $4001
 sta $4005
 lda #15
 sta back
 lda #1
 sta muson
 sta mtk
 lda #$ff
 sta hib
 sta hib+1
 rts
sound:
 lda 0
 pha
 lda 1
 pha
 lda glow          ; something was taken: black is dark yellow for some frames
 beq @plain
 ldx #$18
 cmp #$80          ; or something hurt: dark red
 bcc :+
 ldx #6
: sec
 sbc #1
 cmp #$80
 bne :+
 lda #0
: sta glow
 cmp #0
 bne :+
 ldx #15
: stx back
 lda pand          ; it is written in the frames that send something
 bne @plain
 inc pand
@plain:
.ifdef NMOVE
 jsr watch
.endif
 ldx sfxq
 beq :+
 lda fxl,x
 sta fxp
 lda fxh,x
 sta fxp+1
 lda #0
 sta sfxq
 sta fxt
: lda muson
 beq play
 dec mtk
 bne play
 jsr row
play:
 ldx #0            ; ---- first guitar
 jsr guitar
 sta $4000
 lda prl
 sta $4002
 lda prh
 cmp hib           ; writing it again would click
 beq :+
 sta hib
 sta $4003
: ldx #1           ; ---- second guitar, or the effect
 jsr guitar
 ldy fxp+1
 bne effect
 sta $4004
 clc               ; a little out of tune with the first: together they sound as one distorted guitar
 lda prl
 adc prh
 sta $4006
 lda prh
 adc #0
 cmp hib+1
 beq tri
 sta hib+1
 sta $4007
 jmp tri
effect:
 sty 1
 lda fxp
 sta 0
 lda fxt           ; every step lasts two frames
 eor #1
 sta fxt
 beq tri
 jsr fxget         ; the four bytes of the step are in the bank of the weapon
 ldy #0
 lda fxb
 bne :+
 sty fxp+1         ; over
 lda #$30
 sta $4004
 lda #$ff
 sta hib+1
 bne tri
: sta $4004
 lda fxb+1
 sta $4006
 lda fxb+2
 cmp hib+1
 beq :+
 sta hib+1
 sta $4007
: lda fxb+3
 pha
 lsr
 lsr
 lsr
 lsr
 ora #$30
 sta fxn
 pla
 and #15
 sta fxm
 lda fxp
 clc
 adc #4
 sta fxp
 bcc tri
 inc fxp+1
tri:               ; ---- bass, under the skin of kick and toms
 ldx tsd
 beq @bass
 lda tdr+1,x
 bmi :+
 sta prh
 lda tdr,x
 inc tsd
 inc tsd
 bne @on
: lda #0
 sta tsd
@bass: ldx bass
 cpx #2
 bcs :+
 lda #$80
 sta $4008
 bne noise
: lda trih,x
 sta prh
 lda tril,x
@on: sta $400a
 lda #$ff
 sta $4008
 lda prh
 sta $400b
noise:             ; ---- the louder of drums and effect
 ldy #$30
 ldx nsd
 beq :+
 ldy ndr,x
 beq @end
 lda ndr+1,x
 sta $400e
 inc nsd
 inc nsd
 bne :+
@end: sty nsd
 ldy #$30
: lda fxp+1
 beq :+
 cpy fxn
 bcs :+
 ldy fxn
 lda fxm
 sta $400e
: sty $400c
 lda #8
 sta $400f
 pla
 sta 1
 pla
 sta 0
 rts
; guitar X: its loudness and wave in A, its period in prl and prh
guitar:
 ldy note,x
 lda perl,y
 sta prl
 lda perh,y
 sta prh
 cpy #2
 bcs :+
 lda #$30
 rts
: inc age,x
 bne :+
 dec age,x
: ldy age,x
 cpy #12           ; the notes that are held tremble, up to half a semitone higher
 bcc @loud
 tya
 and #7
 tay
 lda trem,y
 beq @loud
 pha
 lda prh
 sta 0
 lda prl
.repeat 5
 lsr 0
 ror
.endrepeat
 tay
 pla
 lsr               ; 1: half of it
 tya
 bcc :+
 lsr
: eor #$ff
 sec
 adc prl
 sta prl
 bcs @loud
 dec prh
@loud: lda rel,x
 beq :++
 cmp #2            ; at 1 it is silent, and stays so
 bcc :+
 dec rel,x
: lsr
 ldy wave,x
 sty 0
 ora 0
 rts
: ldy age,x
 cpy #ENV-1
 bcc :+
 ldy #ENV-1
: lda env,y
 cpx #0
 beq :+
 sec
 sbc #2
: ora wave,x
 rts
wave: .byte $70,$B0
env: .byte 13,12,11,10,10,9,9,8,8,8,8,8,8,8,8,8,8,8,7,7,7,7,7,7,6,6,6,6,6,6,6,5
ENV=*-env
trem: .byte 2,1,0,0,0,1,2,2
row:
 lda mfr
 clc
 adc #TEMPOF
 sta mfr
 lda #TEMPO
 adc #0
 sta mtk
 ldy mbar
 ldx ord0,y
 jsr get
 ldx #0
 jsr strum
 ldy mbar
 ldx ord1,y
 jsr get
 ldx #1
 jsr strum
 ldy mbar
 ldx ord2,y
 jsr get
 beq :+
 sta bass
: ldy mbar
 ldx ord3,y
 jsr get
 beq @no
 pha
 and #15
 tay
 lda nds,y
 sta nsd
 pla
 lsr
 lsr
 lsr
 lsr
 beq @no
 tay
 lda tds,y
 sta tsd
@no: inc mrow
 lda mrow
 and #31
 sta mrow
 bne :+
 inc mbar
 lda mbar
 cmp #BARS
 bne :+
 lda #0
 sta mbar
: rts
get: lda patl,x
 sta 0
 lda path,x
 sta 1
 ldy mrow
 lda (0),y
 rts
strum: cmp #0
 beq @no      ; 0 nothing, 1 let it go, or a new note
 cmp #1
 beq @off
 sta note,x
 lda #0
 sta age,x
 sta rel,x
 lda #$ff          ; the pick: the wave starts again
 sta hib,x
@no: rts
@off: ldy note,x
 cpy #2
 bcc @no
 lda rel,x
 bne @no
 lda #8
 sta rel,x
 rts
.ifdef NMOVE
; doors and lifts are heard by looking at their state, so that the program that moves them knows nothing of sounds.
; A door that finds the player under it goes back at once: closing is heard only two images later, when it moves for sure
watch:
 ldy #0
 lda done
 cmp wdn
 beq :+
 sta wdn
 iny
: sty 0
 ldx #NMOVE-1
@m: lda mst,x
 cmp wst,x
 bne @new
 lda wpd,x
 beq @n
 lda 0
 beq @n
 dec wpd,x
 bne @n
 lda #SFX_DOORC
 bne @play
@new: ldy wst,x
 sta wst,x
 cmp #0
 bne :+
 cpy #3            ; still again: it came back, or the level started over, which makes no sound
 bne @n
 lda wpd,x         ; shut before the two images
 beq @stop
 lda #0
 sta wpd,x
 lda #SFX_DOORC
 bne @play
: pha
 lda #0
 sta wpd,x
 pla
 cmp #3
 bne :+
 lda mceil,x
 beq @lift
 lda #2
 sta wpd,x
 bne @n
: cmp #1
 bne @stop
 cpy #3
 beq @n
 lda mceil,x
 beq @lift
 lda #SFX_DOOR
 bne @play
@lift: lda #SFX_LIFT
 bne @play
@stop: lda mceil,x
 bne @n
 lda #SFX_LIFTE
@play: sta sfxq
@n: dex
 bpl @m
 rts
.endif
; drums: loudness and tone of the noise, a pair a frame
nds: .byte 0,nhat-ndr,nride-ndr,nbell-ndr,nsnare-ndr,ncrash-ndr,nsncr-ndr,nkick-ndr,nchoke-ndr
ndr: .byte 0
nhat: .byte $36,2,$35,2,$34,2,$33,2,$33,2,$32,2,$32,2,$31,2,$31,2,0
nride: .byte $35,1,$34,1,$33,1,$32,1,$32,1,$31,1,$31,1,0
nbell: .byte $36,0,$34,1,$33,0,$33,1,$32,0,$32,1,$31,0,$31,1,0
nsnare: .byte $3c,8,$3b,6,$39,5,$37,5,$35,5,$34,5,$33,5,$32,5,$31,5,0
ncrash: .byte $3b,3,$3a,4,$39,3,$38,3,$38,4,$37,3,$37,3,$36,4,$36,3,$35,3,$35,3,$34,3,$34,3,$33,3,$33,3,$33,3,$32,3,$32,3,$32,3,$31,3,$31,3,$31,3,0
nsncr: .byte $3d,8,$3c,6,$3b,4,$39,4,$38,3,$38,4,$37,3,$37,3,$36,4,$36,3,$35,3,$35,3,$34,3,$34,3,$33,3,$33,3,$32,3,$32,3,$32,3,$31,3,$31,3,0
nkick: .byte $3a,12,$38,13,$35,14,$32,14,0
nchoke: .byte $36,3,$34,3,$33,3,$32,3,$31,3,0
tds: .byte 0,tkick-tdr,ttom1-tdr,ttom2-tdr,ttom3-tdr,ttom4-tdr
.define TP(f) .word 1789773/32/f-1
tdr: .byte 0
tkick: TP 190
 TP 120
 TP 80
 TP 55
 .byte 0,$ff
ttom1: TP 260
 TP 230
 TP 205
 TP 185
 TP 170
 TP 160
 .byte 0,$ff
ttom2: TP 215
 TP 190
 TP 170
 TP 155
 TP 140
 TP 130
 .byte 0,$ff
ttom3: TP 180
 TP 160
 TP 142
 TP 128
 TP 116
 TP 108
 .byte 0,$ff
ttom4: TP 140
 TP 122
 TP 108
 TP 97
 TP 88
 TP 82
 .byte 0,$ff
.include "sound.inc"
