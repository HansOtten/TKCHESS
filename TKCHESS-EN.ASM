;*******************************************************
;*                                                     *
;* CHESS PROGRAM         JUNIOR AND KIM                *
;*                                                     *
;* AUTHOR : THEO KORTEKAAS                             *
;*******************************************************
;*******************************************************
;
; SELECT THE VERSION :
;   WITH EXPANDED    : EXPANDED VERSION , OPENINGS AND QUICK
;                      ALSO NEEDS MEMORY FROM $0500 THROUGH $09FF
;   WITHOUT EXPANDED : ORIGINAL VERSION FOR KIM-1 WITH 1K
;                      MEMORY $0000 THROUGH $03FF AND $1780 THROUGH $17E1
; FOR THE 1K VERSION : PUT A ; IN FRONT OF THE NEXT LINE
;
#DEFINE EXPANDED
;
CHESS   .ORG    $0000
;
;
; ZERO PAGE LOCATIONS
;
ZP      .EQU    $0000
ZETI    .EQU    ZP+$00       ; INTERNAL REPRESENTATION OF MOVE
ZETII   .EQU    ZP+$01       ; ZETI CONTAINS PROMOTION PIECE, IF ANY
ZETIII  .EQU    ZP+$02       ; ZETII TO SQUARE AND ZETIII FROM SQUARE
PROM    .EQU    ZP+$03       ; PIECE CODE AS RESULT OF PROMOTION
NAAR    .EQU    ZP+$04       ; TO SQUARE   : HEX 00 - 3F
VAN     .EQU    ZP+$05       ; FROM SQUARE : HEX 00 - 3F
NZET    .EQU    ZP+$06       ; NUMBER OF VALID MOVES PER LEVEL
ITZ     .EQU    ZP+$07       ; INDEX TABLE OF POSSIBLE MOVES
ZWRD    .EQU    ZP+$08       ; MOVE VALUE PER LEVEL
STUK    .EQU    ZP+$09       ; CODE OF PIECE BEING MOVED
ROCO    .EQU    ZP+$0A       ; CASTLING CODE
WRDE    .EQU    ZP+$0B       ; VALUE OF POSITION
NIVO    .EQU    ZP+$0C       ; NUMBER OF HALF MOVES
CZA     .EQU    ZP+$0D       ; CODE MAKE MOVE
CZO     .EQU    ZP+$0E       ; CODE INVALID MOVE
PZET    .EQU    ZP+$0F       ; HIGHEST NUMBER OF VALID MOVES LEVEL 2
CZET    .EQU    ZP+$10       ; CODE TYPE OF MOVE
MAXI    .EQU    ZP+$11       ; MAX NUMBER OF MOVES NORMAL
MAXII   .EQU    ZP+$12       ; MAX NUMBER OF HALF MOVES FOR CAPTURES
EPS     .EQU    ZP+$13       ; SQUARE NUMBER OF PAWN TO CAPTURE EN PASSANT
HULP    .EQU    ZP+$14
WIS     .EQU    ZP+$90       ; TOGGLE CALCULATION STAGE
OZET    .EQU    ZP+$91
DSPI    .EQU    ZP+$F9       ; DISPLAY BUFFER
DSPII   .EQU    ZP+$FA
DSPIII  .EQU    ZP+$FB
STOP    .EQU    $003E
;
; MONITOR ADDRESSES
;
LOAD    .EQU    $1873        ; NOT APPLICABLE TO BASIC JUNIOR
MONI    .EQU    $1C00
SCANDS  .EQU    $1F1F        ; JUNIOR : $1D8E
;
; PIA TIMER ADDRESS
;
TIMER   .EQU    $1704        ; JUNIOR : $1AF4
;
; NMI VECTOR
;
VECT    .EQU    $17FA        ; JUNIOR : $1A7A
;
; ZERO PAGE CONSTANTS
;
        .ORG    $0015
;
CKAZ    .BYTE   $FF          ; CODE COLOUR TO MOVE
BORD    .BYTE   $84          ; REPRESENTATION OF CHESSBOARD 64 POSITIONS
        .BYTE   $83          ; NUMBERED HEX 00 - 3F
        .BYTE   $85
        .BYTE   $86          ; POS 00 = A1 , POS 01 = B1
        .BYTE   $82          ; POS 08 = A2 , POS 3F = H8
        .BYTE   $85
        .BYTE   $83          ; EMPTY SQUARE = 00
        .BYTE   $84          ; WHITE PAWN = 80
        .BYTE   $80          ;       KING = 82
        .BYTE   $80          ;     KNIGHT = 83
        .BYTE   $80          ;       ROOK = 84
        .BYTE   $80          ;     BISHOP = 85
        .BYTE   $80          ;      QUEEN = 86
        .BYTE   $80          ; BLACK PAWN = C1
        .BYTE   $80          ;       KING = C2
        .BYTE   $80          ;     KNIGHT = C3
        .BYTE   $00          ;       ROOK = C4
        .BYTE   $00          ;     BISHOP = C5
        .BYTE   $00          ;      QUEEN = C6
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $00
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C1
        .BYTE   $C4
        .BYTE   $C3
        .BYTE   $C5
        .BYTE   $C6
        .BYTE   $C2
        .BYTE   $C5
        .BYTE   $C3
        .BYTE   $C4
PTZ     .BYTE   $00
        .BYTE   $05
        .BYTE   $0A
        .BYTE   $13
        .BYTE   $1C
        .BYTE   $0E
        .BYTE   $0A
TSW     .BYTE   $01
        .BYTE   $01
        .BYTE   $00
        .BYTE   $03
        .BYTE   $05
        .BYTE   $03
        .BYTE   $08
TZET    .BYTE   $05
        .BYTE   $0F
        .BYTE   $A4
        .BYTE   $24
        .BYTE   $00
        .BYTE   $15
        .BYTE   $1F
        .BYTE   $B4
        .BYTE   $34
        .BYTE   $00
        .BYTE   $06
        .BYTE   $16
        .BYTE   $22
        .BYTE   $A2
        .BYTE   $26
        .BYTE   $36
        .BYTE   $A6
        .BYTE   $B6
        .BYTE   $00
        .BYTE   $2E
        .BYTE   $3E
        .BYTE   $AE
        .BYTE   $BE
        .BYTE   $66
        .BYTE   $76
        .BYTE   $E6
        .BYTE   $F6
        .BYTE   $00
        .BYTE   $06
        .BYTE   $16
        .BYTE   $22
        .BYTE   $A2
RCTI    .BYTE   $00
        .BYTE   $04
        .BYTE   $07
        .BYTE   $38
        .BYTE   $3C
        .BYTE   $3F
RCTII   .BYTE   $40
        .BYTE   $C0
        .BYTE   $80
        .BYTE   $10
        .BYTE   $30
        .BYTE   $20
;
; INITIALISATION
;
        .ORG    $0000
;
INIT    JMP     INII
INIV    LDY     #$00
        LDX     #$1F
YNIZ    STY     BORD+$10,X
        DEX
        BPL     YNIZ
        STY     ROCO
        STY     WRDE
        STX     WIS
        JMP     BREAK        ; JUNIOR : 4C 00 1A
;
; INITIALISATION PART 2
;
        .ORG    $0026
;
INII    LDA     #$EA         ; NOP  REPLACE INSTRUCTION AT 0000
        STA     INIT
        LDA     #$85         ; STAZ
        STA     INIT+$01
        NOP
        NOP
        NOP
        LDX     #$05
INIIII  LDA     STOP,X       ; SET NMI IRQ AND BRK VECTOR
        STA     VECT,X       ; JUNIOR : 9D 7A 1A
        DEX
        BPL     INIIII
        JMP     LOAD         ; JUNIOR : 4C 03 00 , NO LOAD ON BASIC JUNIOR
;
        .BYTE   $92          ; STOP NMI VECTOR
        .BYTE   $00
RSET    .BYTE   $00          ; RST VECTOR
        .BYTE   $1C
BRK     .BYTE   $80          ; JUNIOR : $00
        .BYTE   $17          ;        $1A BRK VECTOR
;
;
; MAIN ROUTINE
;
        .ORG    $0092
;
HFD     LDY     #$00         ; COME HERE AFTER STOP KEY
        LDX     #$01
MI      LDA     DSPII,X
        CLC
        ADC     #$5F
        STA     DSPII,X
        LSR     A
        LSR     A
        LSR     A
        LSR     A
        STA     HULP
        LDA     DSPII,X
        AND     #$07
        ASL     A
        ASL     A
        ASL     A
        ORA     HULP
        STA     ZETII,X
        DEX
        BPL     MI
        STX     WIS
        JMP     MV           ; JUNIOR : 4C 42 1A
;
; MAIN ROUTINE PART BREAK
; JUNIOR : PLACE ROUTINE FROM $1A00 THROUGH $1A61
;
        .ORG    $1780
;
BREAK   STY     ZETI         ; COME HERE AFTER BRK INSTRUCTION
        LDX     WIS
        BEQ     DISP
        TXS
        INX
        STX     CZA
        STX     WIS
        STX     PZET
        STX     NIVO
        LDX     #$02
        STX     MAXI
        LDX     #$03
        STX     MAXII
#IFDEF EXPANDED
        JSR     SROPEN       ; PATCH 1798 OPENINGS
#ELSE
        JSR     CALC         ; PATCH HERE FOR EXTENSION
#ENDIF
        LDA     ZWRD
        STA     DSPI
        CPY     NZET
        BEQ     CODE
        LDX     #$01
MIII    LDA     ZETII,X
        LSR     A
        LSR     A
        LSR     A
        STA     HULP
        LDA     ZETII,X
        AND     #$07
        ASL     A
        ASL     A
        ASL     A
        ASL     A
        ORA     HULP
        CLC
        ADC     #$A1
        STA     DSPII,X
        DEX
        BPL     MIII
        LDA     ZETI
        STA     DSPI
;
; MAIN ROUTINE MAKE MOVE
; X CONTAINS $FF
;
MV      STX     CZA
        TXS
        INX
        STX     NIVO
        INX
        STX     MAXI
        STX     MAXII
        JSR     CALC
FOUT    LDA     #$FF
        STA     DSPI
CODE    LDA     #$C0
        STA     DSPIII
        LDA     #$DE
        STA     DSPII
DISP    JSR     SCANDS
        JMP     DISP         ; JUNIOR : 4C 8E 1D
;
; SUBROUTINE MOVE
; CASTLING
;
        .ORG    $00B6
;
MVRO    LDA     #$01
        CMP     NIVO
        BNE     MVY
        STY     PZET
MVY     JSR     MOVE         ; JUNIOR : 20 C2 00
        RTS
;
; JUNIOR : PLACE FROM $1A62 THROUGH $1A6E
PTCH    LDY     VAN          ; EMERGENCY MEASURE
        CPY     #$3B         ; TO PREVENT
        BNE     BRC          ; THE QUEEN FROM BEING
        STX     OZET         ; BROUGHT INTO PLAY
BRC     LDX     PZET         ; TOO EARLY
        CPX     OZET
        RTS
        .BYTE   $00
;
; MOVE
; JUNIOR : PLACE FROM $00C2 THROUGH $00E0
;
MOVE    STY     CZO
        LDX     NAAR
        LDA     BORD,X
        STA     STUK
        BNE     BIO          ; JUNIOR : D0 34
        CPY     NZET
        BEQ     BO           ; JUNIOR : F0 41
        LDA     MAXI
        CMP     NIVO
        BCS     BO           ; JUNIOR : B0 3B
        INC     NZET
        LDA     WRDE
        CMP     ZWRD
        BMI     BJ
        STA     ZWRD
BJ      RTS
;
        .ORG    $0100
;
BIO     EOR     CKAZ
        AND     #$40
        BEQ     EXM
        LDA     BORD,X
        AND     #$07
        CMP     #$02
        BNE     BO
        DEC     CZO
EXM     RTS
;
BO      LDX     #$08
BOI     LDA     PROM,X
        PHA
        DEX
        BPL     BOI
        LDY     #$06
        LDA     ROCO
BIA     LDX     RCTI-$01,Y
        CPX     VAN
        BEQ     BIB
        CPX     NAAR
        BNE     BIC
BIB     ORA     RCTII-$01,Y
BIC     DEY
        BNE     BIA
        STA     ROCO
        LDX     VAN
        LDA     BORD,X
        STY     BORD,X
        LDX     NAAR
        STA     BORD,X
        LDA     STUK
        BEQ     BID
        AND     #$07
        TAX
        LDA     WRDE
        CLC
        ADC     TSW,X
        STA     WRDE
BID     LDA     WRDE
        STA     ZWRD
        LDA     MAXII
        CMP     NIVO
        BCC     BRA
        JSR     CALC
BRA     LDX     #$00
BIE     PLA
        STA     PROM,X
        INX
        CPX     #$05
        BNE     BIE
        BIT     CZO
        INC     CZO
        PLA
        BVS     BIK
        INC     NZET
        BIT     VAN
        BVS     BIK
        LDX     NIVO
        CPX     #$01
        BNE     BIJ
        BIT     CZA
        BVS     BIH
        CMP     ZWRD
        BNE     BIF
        JSR     PTCH         ; JUNIOR : 20 62 1A
        NOP
        BNE     BIF
        CMP     TIMER        ; JUNIOR : CD F4 1A
BIF     BPL     BIK
        LDX     OZET
        STX     PZET
        LDX     #$02
BIG     LDA     PROM,X
        STA     ZETI,X
        DEX
        BPL     BIG
        BMI     BIL
;
BIH     LDX     #$02
BII     LDA     PROM,X
        CMP     ZETI,X
        BNE     BIJ
        DEX
        BPL     BII
        BRK
;
BIJ     CMP     ZWRD
        BMI     BIL
BIK     STA     ZWRD
BIL     LDX     NAAR
        LDY     BORD,X
        PLA
        STA     BORD,X
        LDX     VAN
        STY     BORD,X
        PLA
        STA     ROCO
        PLA
        STA     WRDE
        LDY     #$00
        RTS
;
; SUBROUTINE CALC
;
        .ORG    $0200
;
CALC    INC     NIVO
#IFDEF EXPANDED
        JSR     QUICK        ; PATCH 0202 QUICK
        NOP
#ELSE
        LDA     #$C0
        STA     ZWRD
#ENDIF
        EOR     CKAZ
        STA     CKAZ
        TYA
        STA     NZET
        SEC
        SBC     WRDE
        STA     WRDE
        LDA     #$3F
        STA     VAN
BOZ     LDX     VAN
        LDA     BORD,X
        BEQ     BOM
        EOR     CKAZ
        AND     #$40
        BNE     BOM
        LDA     BORD,X
        AND     #$07
        TAX
        LDA     PTZ,X
        STA     ITZ
BOA     LDX     VAN
        STX     NAAR
BOC     LSR     NAAR
        LSR     NAAR
        LSR     NAAR
        TXA
        AND     #$07
        TAX
        LDY     ITZ
        LDA     TZET,Y
        LDY     #$02
BOD     ASL     A
        BCS     BOG
        ASL     A
        BCC     BOE
        INX
BOE     ASL     A
        BCC     BOF
        INX
BOF     CPX     #$08
        BCC     BOZZ
        BCS     BOL
BOG     ASL     A
        BCC     BOH
        DEX
BOH     ASL     A
        DEX
        BMI     BOL
BOZZ    DEY
        BEQ     BOO
        STX     HULP
        LDX     NAAR
        BPL     BOD
BOJ     JSR     MOVE         ; JUNIOR : 20 C2 00
BOK     PLA
        STA     EPS
        BIT     CZO
        BVS     BON
        LDA     ZWRD
#IFDEF EXPANDED
        JMP     QCKII        ; PATCH 026E QUICK
        NOP
#ELSE
        CMP     #$41
        BEQ     BON
#ENDIF
        LDX     VAN
        LDA     BORD,X
        AND     #$04
        BEQ     BOL
        LDX     NAAR
        LDA     BORD,X
        BEQ     BOC
BOL     INC     ITZ
        LDX     ITZ
        LDA     TZET,X
        BNE     BOA
BOM     DEC     VAN
        BPL     BOZ
        LDY     #$00
        JMP     BN
BON     JMP     BBD
BOO     STA     CZET
        TXA
        ASL     A
        ASL     A
        ASL     A
        ORA     HULP
        STA     NAAR
        LDA     EPS
        PHA
        STY     PROM
        BIT     CZET
        BMI     BIIZ
        BVC     BA
BIIZ    STY     EPS
        BPL     BG
        BVC     BOJ
        LDA     NAAR
        BIT     CKAZ
        CMP     #$20
        BVC     BE
        BCC     BOK
        BCS     BF
;
; PAWN CAPTURES DIAGONALLY
;
BA      LDX     NAAR
        LDA     BORD,X
        BEQ     BB
        STY     EPS
        BNE     BH
;
; PAWN CAPTURES EN PASSANT
;
BB      CPX     EPS
        BNE     BL
        LDY     #$08
        BIT     CKAZ
BC      INX
        BVS     BD
        DEX
        DEX
BD      DEY
        BNE     BC
        STY     EPS
        LDA     BORD,X
        STY     BORD,X
        PHA
        TXA
        PHA
        INC     WRDE
        JSR     MOVE         ; JUNIOR : 20 C2 00
        DEC     WRDE
        PLA
        TAX
        PLA
        STA     BORD,X
        BNE     BL
;
; PAWN TWO SQUARES FORWARD
;
BE      BCS     BL
BF      CLC
        ADC     VAN
        LSR     A
        TAX
        LDA     BORD,X
        BNE     BL
        STX     EPS
BG      LDX     NAAR
        LDA     BORD,X       ; PAWN ONE SQUARE FORWARD
        BNE     BL
;
; PAWN PROMOTION
;
BH      CPX     #$08
        BCC     BI
        CPX     #$38
        BCC     BM
BI      LDX     VAN
        LDA     BORD,X
        PHA
        ORA     #$03
        STA     PROM
BJZZ    LDA     PROM
        LDX     VAN
        STA     BORD,X
        AND     #$07
        CMP     #$07
        BEQ     BK
        TAX
        LDA     WRDE
        PHA
        CLC
        ADC     TSW,X
        STA     WRDE
        DEC     WRDE
        JSR     MOVE         ; JUNIOR : 20 C2 00
        PLA
        STA     WRDE
        INC     PROM
        BNE     BJZZ
BK      PLA
        STA     BORD,X
BL      JMP     BOK
BM      JMP     BOJ
;
; TEST FOR CHECK
;
BN      LDA     EPS
        PHA
        STY     EPS
        LDA     #$40
        STA     VAN
        STA     NAAR
        ASL     NZET
        JSR     MOVE         ; JUNIOR : 20 C2 00
        LDX     #$BF
        LDA     NZET
        BEQ     BBB
        LSR     NZET
        BCC     BBC
;
; KINGSIDE CASTLING
;
        JSR     RC
        BCS     BONZ
        INX
        LDA     BORD,X
        STX     NAAR
        INX
        ORA     BORD,X
        BNE     BONZ
        ASL     NZET
        JSR     MOVE         ; JUNIOR : 20 C2 00
        LSR     NZET
        BCC     BONZ
        LDX     VAN
        INX
        INX
        STX     NAAR
        INX
        LDA     BORD,X
        STY     BORD,X
        DEX
        DEX
        STA     BORD,X
        JSR     MVRO
        LDX     VAN
        INX
        LDA     BORD,X
        STY     BORD,X
        INX
        INX
        STA     BORD,X
;
; QUEENSIDE CASTLING
;
BONZ    JSR     RC
        ASL     A
        BCS     BBA
        DEX
        STX     NAAR
        LDA     BORD,X
        DEX
        ORA     BORD,X
        DEX
        ORA     BORD,X
        BNE     BBA
        ASL     NZET
        JSR     MOVE         ; JUNIOR : 20 C2 00
        LSR     NZET
        BCC     BBA
        LDX     VAN
        DEX
        DEX
        STX     NAAR
        DEX
        DEX
        LDA     BORD,X
        STY     BORD,X
        INX
        INX
        INX
        STA     BORD,X
        JSR     MVRO
        LDX     VAN
        DEX
        LDA     BORD,X
        STY     BORD,X
        DEX
        DEX
        DEX
        STA     BORD,X
;
; END ROUTINE CALC
;
BBA     LDX     NZET
        BNE     BBC
BBB     STX     ZWRD
BBC     PLA
        STA     EPS
BBD     TYA
        SEC
        SBC     ZWRD
        STA     ZWRD
        TYA
        SEC
        SBC     WRDE
        STA     WRDE
        LDA     CKAZ
        EOR     #$FF
        STA     CKAZ
        DEC     NIVO
        LDX     NIVO
        CPX     #$02
        BNE     EXCL
        LDA     NZET
        STA     OZET
EXCL    RTS
;
        NOP
        NOP
        NOP
;
; INSPECT CASTLING
; CODE ROCO
;
RC      LDX     #$04
        LDA     ROCO
        BIT     CKAZ
        BVC     ROI
        LDX     #$3C
        ASL     A
        ASL     A
ROI     STX     VAN
        ASL     A
        RTS
;
; PATCHES FOR COMPUTER PLAYS BLACK
;
        .ORG    $0010
;
        STY     DSPI
        JMP     CODE
;
;
;
; EXPANDED VERSION : OPENINGS , QUICK AND TABLES
;
#IFDEF EXPANDED
;
; SUBROUTINE TO ENTER OPENINGS
; OPENINGS IN TABLE OTABI OTABII AND OTABD
;
; PATCH 1798 JSR OPEN 20 01 05
;
        .ORG    $0500
;
; FIX : PTR WAS 00. THIS SOURCE IS THE COMPUTER PLAYS BLACK VERSION
;       COMPUTER PLAYS WHITE : PTR = 00
;       SET PTR BACK TO 01 BEFORE EACH NEW GAME WITH BLACK
PTR     .BYTE   $01          ; COMPUTER PLAYS BLACK : PTR = 01
;
SROPEN  LDX     PTR
OII     LDA     OTABI,X
        STA     HULP
        AND     #$BF
        CMP     ZETIII
        BNE     OIV
        LDA     OTABII,X
        CMP     ZETII
        BNE     OIV
        LDA     OTABD,X
        BEQ     OVI
        TAX
OIII    LDA     OTABI,X
        STA     HULP
        BIT     HULP
        BVS     VS
        CMP     TIMER        ; OR ROL TIMER
        BMI     OV           ; OR BCC OV
VS      AND     #$BF
        STA     ZETIII
        LDA     OTABII,X
        STA     ZETII
        LDA     OTABD,X
        STA     PTR
        RTS
OIV     BIT     HULP
        BVS     OVI
        INX
        BNE     OII
OV      INX
        BNE     OIII
OVI     LDX     #$00
        STX     PTR
        JMP     $0200        ;CONTINUE ORIGINAL ROUTINE
; TABLES WITH OPENINGS +
OTABI   .EQU    $0700
OTABII  .EQU    $0800
OTABD   .EQU    $0900
;
; SUBROUTINE QUICK
; SPEEDS UP CALCULATION
; CAN BE PLACED ANYWHERE, HERE AFTER SROPEN
;
; PATCH IN CHESS PROGRAM +
; 0202 JSR QUICK 20 80 05
; 0205 NOP EA
; 026E JMP QCKII 4C 8C 05
; 0271 NOP EA
;
        .ORG    $0580
;
QUICK   LDA     #$C0
        STA     ZWRD
        LDX     NIVO
        LDA     #$C8
        STA     TABZWD,X
        RTS
QCKII   CMP     #$41
        BEQ     JUMP
        BIT     CZA
        BVS     RET
        LDX     NIVO
        STA     TABZWD,X
        CMP     #$BF
        BEQ     RET
        DEX
        CLC
        ADC     TABZWD,X
        BEQ     RET
        BPL     JUMP
RET     JMP     $0272
JUMP    JMP     $03CE
;
TABZWD  .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
        .BYTE   $C8
;
; TABLES WITH OPENINGS
; FROM DE 6502 KENNER, PAGES 59 - 61, COMPILED BY JOOP TERVOOREN
; THE 14 OPENINGS ARE WRITTEN OUT ON PAGE 62
;
; OTABI  : FROM SQUARE , HEX 00 - 3F
;          + 40 = LAST (OR ONLY) CHOICE IN A SERIES OF MOVES
; OTABII : TO SQUARE , HEX 00 - 3F
; OTABD  : INDEX OF THE NEXT MOVE , 00 = END OF OPENING
;
        .ORG    OTABI
;
; FIX : FIRST BYTE WAS 00 , NOW 40 = END OF SERIES
;       AFTER THE OPENING ENDS PTR = 00. WITH 00 SROPEN THEN WENT ON
;       SEARCHING IN 01 - 04 , AND E.G. B2-B4 LATER IN THE GAME
;       WAS WRONGLY RECOGNISED AS AN OPENING MOVE (SEE ALSO PTR)
;
        .BYTE   $40          ; 00 START POSITION , FIX
        .BYTE   $0C          ; 01 E2-E4
        .BYTE   $0B          ; 02 D2-D4
        .BYTE   $0A          ; 03 C2-C4
        .BYTE   $49          ; 04 B2-B4
        .BYTE   $34          ; 05 E7-E5
        .BYTE   $32          ; 06 C7-C5
        .BYTE   $74          ; 07 E7-E6
        .BYTE   $06          ; 08 G1-F3
        .BYTE   $4B          ; 09 D2-D4
        .BYTE   $79          ; 0A B8-C6
        .BYTE   $64          ; 0B E5XD4
        .BYTE   $05          ; 0C F1-C4
        .BYTE   $45          ; 0D F1-B5
        .BYTE   $43          ; 0E D1-D4
        .BYTE   $7D          ; 0F F8-C5
        .BYTE   $70          ; 10 A7-A6
        .BYTE   $79          ; 11 B8-C6
        .BYTE   $4A          ; 12 C2-C3
        .BYTE   $61          ; 13 B5-A4
        .BYTE   $5B          ; 14 D4-E3
        .BYTE   $7E          ; 15 G8-F6
        .BYTE   $7E          ; 16 G8-F6
        .BYTE   $7E          ; 17 G8-F6
        .BYTE   $4B          ; 18 D2-D4
        .BYTE   $44          ; 19 E1-G1
        .BYTE   $41          ; 1A B1-C3
        .BYTE   $64          ; 1B E5XD4
        .BYTE   $7D          ; 1C F8-E7
        .BYTE   $7D          ; 1D F8-B4
        .BYTE   $52          ; 1E C3XD4
        .BYTE   $45          ; 1F F1-E1
        .BYTE   $42          ; 20 C1-D2
        .BYTE   $62          ; 21 C5-B4
        .BYTE   $71          ; 22 B7-B5
        .BYTE   $7C          ; 23 E8-G8
        .BYTE   $41          ; 24 B1-C3
        .BYTE   $58          ; 25 A4-B3
        .BYTE   $44          ; 26 E1-C1
        .BYTE   $6D          ; 27 F6XE4
        .BYTE   $7C          ; 28 E8-G8
        .BYTE   $7D          ; 29 F8-E8
        .BYTE   $44          ; 2A E1-G1
        .BYTE   $4A          ; 2B C2-C3
        .BYTE   $45          ; 2C F1-C4
        .BYTE   $59          ; 2D B4XC3
        .BYTE   $73          ; 2E D7-D5
        .BYTE   $6A          ; 2F C6-A5
        .BYTE   $5B          ; 30 D4-D5
        .BYTE   $5C          ; 31 E4XD5
        .BYTE   $5A          ; 32 C4-D3
        .BYTE   $52          ; 33 C3-F6
        .BYTE   $6D          ; 34 F6XD5
        .BYTE   $73          ; 35 D7-D5
        .BYTE   $45          ; 36 F1-E1
        .BYTE   $55          ; 37 F3XE5
        .BYTE   $5C          ; 38 E4-E5
        .BYTE   $6A          ; 39 C6-E7
        .BYTE   $6A          ; 3A C6XE5
        .BYTE   $63          ; 3B D5-D4
        .BYTE   $46          ; 3C G1-F3
        .BYTE   $73          ; 3D D7-D6
        .BYTE   $4B          ; 3E D2-D4
        .BYTE   $62          ; 3F C5XD4
        .BYTE   $55          ; 40 F3XD4
        .BYTE   $7E          ; 41 G8-F6
        .BYTE   $41          ; 42 B1-C3
        .BYTE   $70          ; 43 A7-A6
        .BYTE   $42          ; 44 C1-G5
        .BYTE   $74          ; 45 E7-E6
        .BYTE   $4D          ; 46 F2-F4
        .BYTE   $7D          ; 47 F8-E7
        .BYTE   $43          ; 48 D1-F3
        .BYTE   $7B          ; 49 D8-C7
        .BYTE   $44          ; 4A E1-C1
        .BYTE   $79          ; 4B B8-D7
        .BYTE   $4E          ; 4C G2-G4
        .BYTE   $71          ; 4D B7-B5
        .BYTE   $4B          ; 4E D2-D4
        .BYTE   $73          ; 4F D7-D5
        .BYTE   $41          ; 50 B1-C3
        .BYTE   $7E          ; 51 G8-F6
        .BYTE   $42          ; 52 C1-G5
        .BYTE   $7D          ; 53 F8-E7
        .BYTE   $5C          ; 54 E4-E5
        .BYTE   $6D          ; 55 F6-D7
        .BYTE   $4F          ; 56 H2-H4
        .BYTE   $72          ; 57 C7-C5
        .BYTE   $66          ; 58 G5XE7
        .BYTE   $7C          ; 59 E8XE7
        .BYTE   $4D          ; 5A F2-F4
        .BYTE   $7B          ; 5B D8-B6
        .BYTE   $46          ; 5C G1-F3
        .BYTE   $79          ; 5D B8-C6
        .BYTE   $52          ; 5E C3-A4
        .BYTE   $69          ; 5F B6-A5
        .BYTE   $33          ; 60 D7-D5
        .BYTE   $7E          ; 61 G8-F6
        .BYTE   $0A          ; 62 C2-C4
        .BYTE   $46          ; 63 G1-F3
        .BYTE   $4A          ; 64 C2-C4
        .BYTE   $74          ; 65 E7-E6
        .BYTE   $7E          ; 66 G8-F6
        .BYTE   $74          ; 67 E7-E6
        .BYTE   $41          ; 68 B1-C3
        .BYTE   $4C          ; 69 E2-E3
        .BYTE   $41          ; 6A B1-C3
        .BYTE   $7E          ; 6B G8-F6
        .BYTE   $7A          ; 6C C8-F5
        .BYTE   $7D          ; 6D F8-B4
        .BYTE   $4C          ; 6E E2-E3
        .BYTE   $7C          ; 6F E8-G8
        .BYTE   $45          ; 70 F1-D3
        .BYTE   $73          ; 71 D7-D5
        .BYTE   $46          ; 72 G1-F3
        .BYTE   $72          ; 73 C7-C5
        .BYTE   $44          ; 74 E1-G1
        .BYTE   $63          ; 75 D5XC4
        .BYTE   $53          ; 76 D3XC4
        .BYTE   $79          ; 77 B8-D7
        .BYTE   $43          ; 78 D1-E2
        .BYTE   $71          ; 79 B7-B6
        .BYTE   $5B          ; 7A D4-D5
        .BYTE   $59          ; 7B B4XC3
        .BYTE   $46          ; 7C G1-F3
        .BYTE   $72          ; 7D C7-C5
        .BYTE   $5A          ; 7E C4XD5
        .BYTE   $62          ; 7F C5XD4
        .BYTE   $43          ; 80 D1XD4
        .BYTE   $6C          ; 81 E6XD5
        .BYTE   $4C          ; 82 E2-E4
        .BYTE   $79          ; 83 B8-C6
        .BYTE   $45          ; 84 F1-B5
        .BYTE   $6D          ; 85 F6XE4
        .BYTE   $44          ; 86 E1-G1
        .BYTE   $5C          ; 87 E4-F6
        .BYTE   $42          ; 88 C1-G5
        .BYTE   $7D          ; 89 F8-E7
        .BYTE   $45          ; 8A F1-D3
        .BYTE   $74          ; 8B E7-E6
        .BYTE   $53          ; 8C D3XF5
        .BYTE   $6C          ; 8D E6XF5
        .BYTE   $43          ; 8E D1-D3
        .BYTE   $7B          ; 8F D8-C8
        .BYTE   $49          ; 90 B2-B3
        .BYTE   $79          ; 91 B8-A6
        .BYTE   $44          ; 92 E1-G1
        .BYTE   $7D          ; 93 F8-E7
        .BYTE   $4A          ; 94 C2-C4
        .BYTE   $7C          ; 95 E8-G8
        .BYTE   $41          ; 96 B1-C3
        .BYTE   $72          ; 97 C7-C6
        .BYTE   $3E          ; 98 G8-F6
        .BYTE   $32          ; 99 C7-C5
        .BYTE   $74          ; 9A E7-E5
        .BYTE   $41          ; 9B B1-C3
        .BYTE   $74          ; 9C E7-E5
        .BYTE   $46          ; 9D G1-F3
        .BYTE   $79          ; 9E B8-C6
        .BYTE   $4E          ; 9F G2-G3
        .BYTE   $7D          ; A0 F8-B4
        .BYTE   $52          ; A1 C3-D5
        .BYTE   $59          ; A2 B4-C5
        .BYTE   $45          ; A3 F1-G2
        .BYTE   $73          ; A4 D7-D6
        .BYTE   $44          ; A5 E1-G1
        .BYTE   $6D          ; A6 F6XD5
        .BYTE   $5A          ; A7 C4XD5
        .BYTE   $6A          ; A8 C6-D4
        .BYTE   $55          ; A9 F3XD4
        .BYTE   $62          ; AA C5XD4
        .BYTE   $4C          ; AB E2-E3
        .BYTE   $5B          ; AC D4-B6
        .BYTE   $46          ; AD G1-F3
        .BYTE   $7E          ; AE G8-F6
        .BYTE   $4B          ; AF D2-D4
        .BYTE   $62          ; B0 C5XD4
        .BYTE   $55          ; B1 F3XD4
        .BYTE   $74          ; B2 E7-E6
        .BYTE   $41          ; B3 B1-C3
        .BYTE   $7D          ; B4 F8-B4
        .BYTE   $5B          ; B5 D4-B5
        .BYTE   $7C          ; B6 E8-G8
        .BYTE   $42          ; B7 C1-F4
        .BYTE   $79          ; B8 B8-C6
        .BYTE   $5D          ; B9 F4-D6
        .BYTE   $59          ; BA B4XD6
        .BYTE   $61          ; BB B5XD6
        .BYTE   $6D          ; BC F6-E8
        .BYTE   $48          ; BD A2-A3
        .BYTE   $71          ; BE B7-B6
        .BYTE   $46          ; BF G1-F3
        .BYTE   $64          ; C0 E5-E4
        .BYTE   $55          ; C1 F3-D4
        .BYTE   $79          ; C2 B8-C6
        .BYTE   $4C          ; C3 E2-E3
        .BYTE   $6A          ; C4 C6XD4
        .BYTE   $54          ; C5 E3XD4
        .BYTE   $7B          ; C6 D8-F6
        .BYTE   $5B          ; C7 D4-D5
        .BYTE   $7D          ; C8 F8-C5
        .BYTE   $43          ; C9 D1-E2
        .BYTE   $6D          ; CA F6-E7
        .BYTE   $41          ; CB B1-C3
        .BYTE   $7E          ; CC G8-F6
        .BYTE   $4B          ; CD D2-D3
        .BYTE   $5C          ; CE E4XD3
        .BYTE   $4C          ; CF E2XE7
        .BYTE   $62          ; D0 C5XE7
        .BYTE   $33          ; D1 D7-D5
        .BYTE   $34          ; D2 E7-E5
        .BYTE   $7E          ; D3 G8-F6
        .BYTE   $46          ; D4 G1-F3
        .BYTE   $7E          ; D5 G8-F6
        .BYTE   $4C          ; D6 E2-E3
        .BYTE   $76          ; D7 G7-G6
        .BYTE   $4A          ; D8 C2-C4
        .BYTE   $7D          ; D9 F8-G7
        .BYTE   $42          ; DA C1-B2
        .BYTE   $7C          ; DB E8-G8
        .BYTE   $45          ; DC F1-E2
        .BYTE   $7A          ; DD C8-G4
        .BYTE   $44          ; DE E1-G1
        .BYTE   $72          ; DF C7-C6
        .BYTE   $48          ; E0 A2-A4
        .BYTE   $79          ; E1 B8-D7
        .BYTE   $42          ; E2 C1-B2
        .BYTE   $75          ; E3 F7-F6
        .BYTE   $4C          ; E4 E2-E4
        .BYTE   $7D          ; E5 F8XB4
        .BYTE   $45          ; E6 F1-C4
        .BYTE   $7E          ; E7 G8-E7
        .BYTE   $4D          ; E8 F2-F4
        .BYTE   $73          ; E9 D7-D5
        .BYTE   $5C          ; EA E4XD5
        .BYTE   $59          ; EB B4-D6
        .BYTE   $5D          ; EC F4XE5
        .BYTE   $6D          ; ED F6XE5
        .BYTE   $43          ; EE D1-H5
        .BYTE   $74          ; EF E7-G6
        .BYTE   $46          ; F0 G1-F3
        .BYTE   $79          ; F1 B8-D7
        .BYTE   $44          ; F2 E1-G1
        .BYTE   $7C          ; F3 E8-G8
        .BYTE   $42          ; F4 C1-B2
        .BYTE   $74          ; F5 E7-E6
        .BYTE   $59          ; F6 B4-B5
        .BYTE   $70          ; F7 A7-A6
        .BYTE   $48          ; F8 A2-A4
        .BYTE   $68          ; F9 A6XB5
        .BYTE   $58          ; FA A4XB5
        .BYTE   $78          ; FB A8XA1
        .BYTE   $49          ; FC B2XA1
        .BYTE   $73          ; FD D7-D5
        .BYTE   $46          ; FE G1-F3
        .BYTE   $7D          ; FF F8-E7
;
        .ORG    OTABII
;
        .BYTE   $85,$1C,$1B,$1A,$19,$24,$22,$2C,$15,$1B,$2A,$1B,$1A,$21,$1B,$22 ; 00
        .BYTE   $28,$2A,$12,$18,$14,$2D,$2D,$2D,$1B,$06,$12,$1B,$34,$19,$1B,$04 ; 10
        .BYTE   $0B,$19,$21,$3E,$12,$11,$02,$1C,$3E,$3C,$06,$12,$1A,$12,$23,$20 ; 20
        .BYTE   $23,$23,$13,$2D,$23,$23,$04,$24,$24,$34,$24,$1B,$15,$2B,$1B,$1B ; 30
        .BYTE   $1B,$2D,$12,$28,$26,$2C,$1D,$34,$15,$32,$02,$33,$1E,$21,$1B,$23 ; 40
        .BYTE   $12,$2D,$26,$34,$24,$33,$1F,$22,$34,$34,$1D,$29,$15,$2A,$18,$20 ; 50
        .BYTE   $23,$2D,$1A,$15,$1A,$2C,$2D,$2C,$12,$14,$12,$2D,$25,$19,$14,$3E ; 60
        .BYTE   $13,$23,$15,$22,$06,$1A,$1A,$33,$0C,$29,$23,$12,$15,$22,$23,$1B ; 70
        .BYTE   $1B,$23,$1C,$2A,$21,$1C,$06,$2D,$26,$34,$13,$2C,$25,$25,$13,$3A ; 80
        .BYTE   $11,$28,$06,$34,$1A,$3E,$12,$2A,$2D,$22,$24,$12,$24,$15,$2A,$16 ; 90
; AB : E2-E3 , WRONGLY 1C IN ARTICLE
        .BYTE   $19,$23,$22,$0E,$2B,$06,$23,$23,$1B,$1B,$1B,$14,$29,$15,$2D,$1B ; A0
        .BYTE   $1B,$1B,$2C,$12,$19,$21,$3E,$1D,$2A,$2B,$2B,$2B,$3C,$10,$29,$15 ; B0
        .BYTE   $1C,$1B,$2A,$14,$1B,$1B,$2D,$23,$22,$0C,$34,$12,$2D,$13,$13,$34 ; C0
        .BYTE   $34,$23,$24,$2D,$15,$2D,$14,$2E,$1A,$36,$09,$3E,$0C,$1E,$06,$2A ; D0
        .BYTE   $18,$33,$09,$2D,$1C,$19,$1A,$34,$1D,$23,$23,$2B,$24,$24,$27,$2E ; E0
        .BYTE   $15,$33,$06,$3E,$09,$2C,$21,$28,$18,$21,$21,$00,$00,$23,$15,$34 ; F0
;
        .ORG    OTABD
;
        .BYTE   $01,$05,$60,$98,$D1,$08,$3C,$4E,$0A,$0B,$0C,$0E,$0F,$10,$11,$12 ; 00
        .BYTE   $13,$14,$15,$16,$17,$18,$19,$1A,$1B,$1C,$1D,$1E,$1F,$20,$21,$22 ; 10
        .BYTE   $23,$24,$25,$26,$27,$28,$29,$2A,$2B,$2C,$2D,$2E,$2F,$30,$31,$32 ; 20
        .BYTE   $33,$34,$35,$36,$37,$38,$39,$3A,$3B,$00,$00,$00,$3D,$3E,$3F,$40 ; 30
        .BYTE   $41,$42,$43,$44,$45,$46,$47,$48,$49,$4A,$4B,$4C,$4D,$00,$4F,$50 ; 40
        .BYTE   $51,$52,$53,$54,$55,$56,$57,$58,$59,$5A,$5B,$5C,$5D,$5E,$5F,$00 ; 50
        .BYTE   $62,$64,$65,$66,$67,$68,$69,$6A,$6B,$6C,$6D,$7C,$8A,$6E,$6F,$70 ; 60
        .BYTE   $71,$72,$73,$74,$75,$76,$77,$78,$79,$7A,$7B,$00,$7D,$7E,$7F,$80 ; 70
        .BYTE   $81,$82,$83,$84,$85,$86,$87,$88,$89,$00,$8B,$8C,$8D,$8E,$8F,$90 ; 80
        .BYTE   $91,$92,$93,$94,$95,$96,$97,$00,$9B,$AD,$BF,$9C,$9D,$9E,$9F,$A0 ; 90
        .BYTE   $A1,$A2,$A3,$A4,$A5,$A6,$A7,$A8,$A9,$AA,$AB,$AC,$00,$AE,$AF,$B0 ; A0
        .BYTE   $B1,$B2,$B3,$B4,$B5,$B6,$B7,$B8,$B9,$BA,$BB,$BC,$BD,$BE,$00,$C0 ; B0
        .BYTE   $C1,$C2,$C3,$C4,$C5,$C6,$C7,$C8,$C9,$CA,$CB,$CC,$CD,$CE,$CF,$D0 ; C0
        .BYTE   $00,$D4,$E2,$F4,$D5,$D6,$D7,$D8,$D9,$DA,$DB,$DC,$DD,$DE,$DF,$E0 ; D0
        .BYTE   $E1,$00,$E3,$E4,$E5,$E6,$E7,$E8,$E9,$EA,$EB,$EC,$ED,$EE,$EF,$F0 ; E0
        .BYTE   $F1,$F2,$F3,$00,$F5,$F6,$F7,$F8,$F9,$FA,$FB,$FC,$FD,$FE,$FF,$00 ; F0
#ENDIF
; END OF EXPANDED VERSION
;
; QUICKLY PLAY A NEW GAME WITH CHESS IN MEMORY
; TO DO SO, AFTER LOADING PART 1 AND BEFORE LOADING PART 2,
; SAVE THE SECTION 0000 - 0100 TO TAPE
; WHEN DOING SO REPLACE 003B = 4C 03 00
; A NEW GAME CAN BE PLAYED AFTER LOADING THIS TAPE
; AND STARTING AT 0000
;
; NOT IN LISTING: LEFTOVER RAM CONTENTS (MONITOR ZERO PAGE, STACK) IN TKCH1.BIN
;
#DEFINE TAPEDUMP
#IFDEF TAPEDUMP
        .ORG    $00EF
        .BYTE   $00,$00,$00,$FF,$00,$00,$00,$0F,$E3
        .BYTE   $00,$00,$00,$18,$A9,$FF,$C7,$01
        .ORG    $01F8
        .BYTE   $D0,$00,$93,$19,$6C,$19,$67,$18
#ENDIF
        .END
