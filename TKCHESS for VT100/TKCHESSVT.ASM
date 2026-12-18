;***********************************************************************
;
;  TKCHESSVT - the KIM-1 chess program of Theo Kortekaas for a VT100
;              terminal, 80x24
;
;  Chess program: Theo Kortekaas, KIM-Kenner 11
;  Openings     : Joop Tervooren, De 6502 Kenner
;  Screen       : Claude, 2026, after Microchess40.asm, the 40x24
;                 version made for Adam76 of the KIM-1 VT100 MicroChess
;                 (MicroChess (c) 1976-2002 Peter Jennings)
;  KIM-1 VT100 version made for Hans Otten, 2026
;
;  The chess engine is the one of TKCHESS-EN.ASM with EXPANDED defined
;  (openings and QUICK), with its labels and comments. Differences:
;   - code and tables are moved from $0000-$03FF to this program, only
;     the variables and the board are in page zero
;   - the main routine (LED display, STOP key, BRK) is replaced by the
;     terminal routines
;   - changes in the engine itself are marked VT100
;
;  Start:  ORIGIN ($2000), KIM-1 in TTY mode, VT100-compatible terminal
;          80x24 with DEC graphics (ESC ( 0) for the dark squares
;  Memory: $2000 to $2E8D, page zero $00-$7F, the stack in page 1
;
;  Build:  tasm -65 -b TKCHESSVT.ASM TKCHESSVT.BIN
;
;  Keys (upper or lower case):
;    e2e4    from and to square, file then rank; castling: e1g1
;    RETURN  make your move, TKCHESS answers
;    BS      take back a key
;    N       new game, you play white
;    S       swap sides: TKCHESS plays on with your pieces. As first
;            key of a new game: you play black
;    P       TKCHESS makes your move and then its own
;    R       redraw the screen
;    Q       quit to the KIM-1 monitor
;  A pawn on the last rank asks for the new piece: Q, R, B or N
;
;***********************************************************************
;
ORIGIN  .EQU    $2000        ;load and start address
;
;  depth of the calculation, as in the original
;
DEPTH   .EQU    $02          ;half moves, all moves
DEPTHC  .EQU    $03          ;half moves, captures
;
;  KIM-1
;
OUTCH   .EQU    $1EA0        ;print A on TTY, changes A, X, Y
GETCH   .EQU    $1E5A        ;get char from TTY in A, changes X, Y
                             ;(the KIM-1 echoes the character)
KIMMON  .EQU    $1C4F        ;monitor START
TIMER   .EQU    $1704        ;timer, used as random number
;
;***********************************************************************
;
;  PAGE ZERO, CHESS ENGINE
;
;***********************************************************************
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
CKAZ    .EQU    ZP+$15       ; CODE COLOUR TO MOVE
BORD    .EQU    ZP+$16       ; CHESSBOARD 64 POSITIONS, HEX 00 - 3F
;                            ; POS 00 = A1 , POS 01 = B1
;                            ; POS 08 = A2 , POS 3F = H8
;                            ; EMPTY SQUARE = 00
;                            ; WHITE PAWN = 80    BLACK PAWN = C1
;                            ;       KING = 82          KING = C2
;                            ;     KNIGHT = 83        KNIGHT = C3
;                            ;       ROOK = 84          ROOK = C4
;                            ;     BISHOP = 85        BISHOP = C5
;                            ;      QUEEN = 86         QUEEN = C6
BORD40  .EQU    ZP+$56       ; SQUARE 40, MUST BE 00: TEST FOR CHECK (BN)
;                            ; MOVES FROM 40 TO 40
OZET    .EQU    ZP+$57
;
;  page zero, VT100 version
;
QSQ     .EQU    ZP+$58       ;square of TKCHESS's queen at the start (PTCH)
SPSAV   .EQU    ZP+$59       ;stack pointer during MAKEMV
LASTH   .EQU    ZP+$5A       ;<> 0: the last move was made by the player
HUMC    .EQU    ZP+$5B       ;colour of the player: $00 white, $40 black
VIEW    .EQU    ZP+$5C       ;screen square EOR VIEW = board square
OVER    .EQU    ZP+$5D       ;<> 0: the game is over
STATUS  .EQU    ZP+$5E       ;status text, see STTAB
LPIEC   .EQU    ZP+$5F       ;panel: piece, $FF none
LFROM   .EQU    ZP+$60       ;panel: from square
LTO     .EQU    ZP+$61       ;panel: to square
ENTN    .EQU    ZP+$62       ;keys of the move typed so far
ENTBUF  .EQU    ZP+$63       ;the move being typed, 4 bytes
;
IOX     .EQU    ZP+$67       ;X saved around OUTCH/GETCH
IOY     .EQU    ZP+$68       ;Y saved around OUTCH/GETCH
CURX    .EQU    ZP+$69       ;cursor column 1-80
CURY    .EQU    ZP+$6A       ;cursor row 1-24
SAVX    .EQU    ZP+$6B       ;saved X
SPIN    .EQU    ZP+$6C       ;spinner counter
TMP     .EQU    ZP+$6D       ;temporary
IDX     .EQU    ZP+$6E       ;loop index
SQ      .EQU    ZP+$6F       ;square being drawn
PIECE   .EQU    ZP+$70       ;what is on it
TXPTR   .EQU    ZP+$71       ;text pointer, 2 bytes
SAVCK   .EQU    ZP+$73       ;CKAZ, WRDE and EPS saved by ISCHK
SAVWR   .EQU    ZP+$74
SAVEP   .EQU    ZP+$75
;
;  screen layout, squares are 5 columns x 2 rows
;
BCOL    .EQU    5            ;board: first column
BROW    .EQU    3            ;board: first row
PCOL    .EQU    52           ;panel: first column
VALX    .EQU    60           ;column of the values in the panel
ROWYOU  .EQU    6            ;row of "You"
ROWPC   .EQU    8            ;row of "Piece"
ROWKEY  .EQU    12           ;row of "Key"
ROWST   .EQU    13           ;row of the status text
;
;***********************************************************************
;
        .ORG    ORIGIN
;
;***********************************************************************
;
;  MAIN PROGRAM
;
;***********************************************************************
;
START   CLD
        LDX     #$FF
        TXS
        JSR     SCRINI       ;draw the screen
;
;  N: new game, the player has white and starts
;
NEWGAM  LDA     #$00
        LDX     #BORD40      ;clear the engine variables and the board
NG1     STA     ZP,X
        DEX
        BPL     NG1
        LDX     #$07         ;set up the pieces
NG2     LDA     SETP,X
        ORA     #$80
        STA     BORD,X       ;white
        LDA     #$80
        STA     BORD+$08,X
        LDA     SETP,X
        ORA     #$C0
        STA     BORD+$38,X   ;black
        LDA     #$C1
        STA     BORD+$30,X
        DEX
        BPL     NG2
        STX     CKAZ         ;$FF: white to move
        STX     LPIEC        ;no move in the panel
        INX
        STX     OZET
        STX     OVER
        STX     STATUS
        STX     HUMC         ;player is white
        INX
        STX     PTR          ;openings from the start, see SROPEN
        JSR     SETVW        ;white at the bottom
;
;  the player's turn
;
TURN    LDX     #$FF
        TXS
        INX
        STX     ENTN         ;no move being typed
TURN1   JSR     SHOWBD       ;update the board
        JSR     SHOWST       ;and the status
;
GETKEY  JSR     UPDISP       ;update piece, from, to
        JSR     KEYIN        ;get key
        CMP     #'N'
        BEQ     NEWGAM
        CMP     #'R'
        BNE     GK1
        JSR     SCRINI
        JMP     TURN1
GK1     CMP     #'Q'
        BNE     GK2
        LDX     #SCLS-STRS   ;clear the screen
        JSR     PUTS
        JMP     KIMMON
GK2     LDX     OVER         ;game over: no more moves
        BNE     BADKEY
        CMP     #'S'
        BEQ     SWAP
        CMP     #'P'
        BEQ     PLAY
        CMP     #$0D
        BEQ     ENTER
        JMP     INPUT        ;part of a move
;
BADKEY  LDA     #$07         ;BEL
        JSR     COUT
        JMP     GETKEY
;
;  S: swap sides. The player to move becomes TKCHESS
;
SWAP    LDA     HUMC
        EOR     #$40
        STA     HUMC
        JSR     SETVW        ;turn the board
        JSR     SHOWBD
        JSR     NOENT
        JMP     REPLY
;
;  P: TKCHESS makes the move of the player and then its own
;
PLAY    JSR     NOENT
        JSR     THINK
        LDA     OVER
        BNE     TURN
        JSR     SHOWBD
        JSR     UPDISP
        JMP     REPLY
;
NOENT   LDA     #$00         ;forget a move being typed
        STA     ENTN
        STA     LASTH        ;last move not by the player
        STA     STATUS
        JMP     SHOWST
;
;  RETURN: make the player's move
;
ENTER   LDA     ENTN         ;only a whole move
        CMP     #$04
        BNE     BADKEY
        LDX     #$02
        JSR     TOSQ
        STA     ZETII        ;to
        LDX     #$00
        JSR     TOSQ
        STA     ZETIII       ;from
        LDA     #$00
        STA     ZETI         ;no promotion
        LDX     ZETIII
        LDA     BORD,X
        AND     #$07
        CMP     #$02
        BCS     EN3          ;not a pawn
        LDA     ZETII        ;to rank 1 or 8?
        CMP     #$08
        BCC     EN1
        CMP     #$38
        BCC     EN3
EN1     LDA     #STPRO-STTAB ;ask for the piece
        STA     STATUS
        JSR     SHOWST
EN2     JSR     KEYIN
        LDX     #$03
EN2A    CMP     PROKEY,X
        BEQ     EN2B
        DEX
        BPL     EN2A
        LDA     #$07         ;another key: BEL
        JSR     COUT
        JMP     EN2
EN2B    TXA
        CLC
        ADC     #$83         ;N R B Q = $83 - $86, black $C3 - $C6
        ORA     HUMC
        STA     ZETI
EN3     LDA     #$00
        STA     STATUS
        JSR     SHOWST
        JSR     BUSY
        JSR     MAKEMV
        BCS     EN4
        LDA     #STILL-STTAB ;not possible: type it again
        STA     STATUS
        LDA     #$07
        JSR     COUT
        JMP     TURN
EN4     JSR     SETLST       ;show it
        LDA     #$00
        STA     ENTN
        JSR     SHOWBD
        JSR     UPDISP
        LDA     #$01         ;last move by the player
        STA     LASTH
;
;  TKCHESS makes its move
;
REPLY   JSR     THINK
        LDA     OVER
        BNE     REPLY1
        JSR     CHKST        ;check, mate, stalemate?
REPLY1  JMP     TURN
;
;  SETVW: show the board with the player's side at the bottom
;
SETVW   LDX     #$38         ;white: a8 at the top left
        LDA     HUMC
        BEQ     SV1
        LDX     #$07         ;black: h1 at the top left
SV1     STX     VIEW
        JMP     LABELS
;
;  THINK: TKCHESS makes a move for the side to move, from the openings
;  or calculated. No legal move: OVER and STATUS are set.
;  (was the first part of the main routine, BREAK)
;
THINK   JSR     BUSY
        LDX     #$03         ;PTCH looks at the queen of this side
        BIT     CKAZ
        BVS     TH1          ;white to move: D1
        LDX     #$3B         ;black: D8
TH1     STX     QSQ
        LDY     #$00
        STY     ZETI
        STY     CZA
        STY     PZET
        STY     NIVO
        LDX     #DEPTH
        STX     MAXI
        LDX     #DEPTHC
        STX     MAXII
        LDA     LASTH
        BEQ     TH2
        JSR     SROPEN       ;after a move of the player
        JMP     TH3
TH2     JSR     SRPICK       ;after a move of TKCHESS, or first move
TH3     JSR     MAKEMV       ;make the move
        BCS     TH6
;
;  No move: TKCHESS is mated, or CALC did not choose because every move
;  is answered by mate (the original shows C0DE here). Then take the
;  best legal move without looking further.
;
        JSR     LEGAL
        BNE     TH5
        LDX     #STWIN-STTAB ;TKCHESS is mated
        LDA     ZWRD
        BNE     TH4
        LDX     #STPAT-STTAB ;or stalemate
TH4     STX     STATUS
        INC     OVER
        RTS
TH5     JSR     MAKEMV
TH6     LDA     #$00
        STA     LASTH
;
;  SETLST: show move ZETI - ZETIII, just made, in the panel
;
SETLST  LDX     ZETII
        STX     LTO
        LDA     BORD,X
        AND     #$07
        LDY     ZETI         ;promotion: it was a pawn
        BEQ     SL1
        LDA     #$00
SL1     STA     LPIEC
        LDX     ZETIII
        STX     LFROM
        RTS
;
;  MAKEMV: make move ZETI - ZETIII if it is legal: carry set. Else carry
;  clear and nothing is changed. CALC generates all moves and jumps to
;  MVDONE (BIH) when it has found this one.
;  (was the second part of the main routine, MV)
;
MAKEMV  TSX
        STX     SPSAV
        LDX     #$FF
        STX     CZA
        JSR     ONEPLY
        CLC                  ;not found
        RTS
MVDONE  LDX     SPSAV
        TXS
        SEC
        RTS
;
ONEPLY  LDY     #$00         ;only the moves of this side and the
        STY     NIVO         ;test if the king can be taken
        INY
        STY     MAXI
        STY     MAXII
        DEY
        JMP     CALC
;
;  LEGAL: NZET, also in A, is the number of legal moves of the side to
;  move, the best one is in ZETI - ZETIII. Without moves ZWRD is $41 for
;  mate, $00 for stalemate
;
LEGAL   LDA     #$00
        STA     ZETI
        STA     CZA
        STA     PZET
        JSR     ONEPLY
        LDA     NZET
        RTS
;
;  CHKST: is the player in check, mated or stalemated?
;
CHKST   LDA     #$00
        STA     STATUS
        JSR     LEGAL
        BNE     CS2
        LDX     #STLOS-STTAB ;no moves: mate
        LDA     ZWRD
        BNE     CS1
        LDX     #STPAT-STTAB ;or stalemate
CS1     STX     STATUS
        INC     OVER
        RTS
CS2     JSR     ISCHK
        BCC     CS3
        LDA     #STCHK-STTAB
        STA     STATUS
CS3     RTS
;
;  ISCHK: carry set if the side to move is in check. Tries, as CALC does
;  at BN, a move from square 40 to 40 and looks if the king can be taken
;
ISCHK   LDA     CKAZ
        STA     SAVCK
        EOR     #$C0         ;as CALC
        STA     CKAZ
        LDA     WRDE
        STA     SAVWR
        LDA     EPS
        STA     SAVEP
        LDY     #$00
        STY     EPS
        STY     NZET
        LDA     #$40
        STA     VAN
        STA     NAAR
        LDX     #$FF
        STX     CZA
        LDX     #$01
        STX     NIVO
        STX     MAXI
        STX     MAXII
        JSR     MOVE
        LDA     SAVCK
        STA     CKAZ
        LDA     SAVWR
        STA     WRDE
        LDA     SAVEP
        STA     EPS
        SEC
        LDA     NZET         ;1: the king cannot be taken
        BEQ     IC1
        CLC
IC1     RTS
;
;  INPUT: the move is typed as e2e4 into ENTBUF, ENTN counts the keys.
;  After a whole move a letter starts a new one.
;
INPUT   CMP     #$08         ;BS
        BEQ     IN0
        CMP     #$5F         ;DEL (changed by KEYIN)
        BNE     IN1
IN0     LDX     ENTN
        BEQ     IN9
        DEC     ENTN
        JMP     INOK
IN1     LDX     ENTN
        CPX     #$04         ;whole move typed?
        BNE     IN2
        LDX     #$00         ;yes: start again
IN2     STA     TMP
        TXA
        AND     #$01
        BNE     IN3
        LDA     TMP          ;want a letter A-H
        CMP     #'A'
        BCC     IN9
        CMP     #'I'
        BCS     IN9
        BCC     IN4
IN3     LDA     TMP          ;want a digit 1-8
        CMP     #'1'
        BCC     IN9
        CMP     #'9'
        BCS     IN9
IN4     STA     ENTBUF,X
        INX
        STX     ENTN
        CPX     #$02
        BNE     IN5
        LDX     #$00         ;from square: one of yours?
        JSR     OWNAT
        BCS     INOK
        LDA     #$00         ;no: start again
        BEQ     IN6
IN5     CPX     #$04
        BNE     INOK
        LDX     #$02         ;to square: not one of yours
        JSR     OWNAT
        BCC     INOK
        LDA     #$02         ;yes: type the to square again
IN6     STA     ENTN
IN9     JMP     BADKEY
INOK    LDA     STATUS       ;"not possible" goes away
        CMP     #STILL-STTAB
        BNE     INOK1
        LDA     #$00
        STA     STATUS
        JSR     SHOWST
INOK1   JMP     GETKEY
;
;  TOSQ: the square for the letter and digit at ENTBUF+X in A
;
TOSQ    LDA     ENTBUF+1,X   ;rank: digit - "1"
        SEC
        SBC     #'1'
        ASL     A
        ASL     A
        ASL     A
        STA     TMP
        LDA     ENTBUF,X     ;file: letter - "A"
        SEC
        SBC     #'A'
        ORA     TMP
        RTS
;
;  OWNAT: carry set if one of the player's pieces is on the square at
;  ENTBUF+X
;
OWNAT   JSR     TOSQ
        TAX
        LDA     BORD,X
        CLC
        BEQ     OA1          ;empty
        EOR     HUMC
        AND     #$40
        BNE     OA1
        SEC
OA1     RTS
;
;***********************************************************************
;
;  CHESS ENGINE, THEO KORTEKAAS
;
;***********************************************************************
;
; SUBROUTINE MOVE
; CASTLING
;
MVRO    LDA     #$01
        CMP     NIVO
        BNE     MVY
        STY     PZET
MVY     JSR     MOVE
        RTS
;
PTCH    LDY     VAN          ; EMERGENCY MEASURE
        CPY     QSQ          ; TO PREVENT (VT100: WAS #$3B)
        BNE     BRC          ; THE QUEEN FROM BEING
        STX     OZET         ; BROUGHT INTO PLAY
BRC     LDX     PZET         ; TOO EARLY
        CPX     OZET
        RTS
;
; MOVE
;
MOVE    STY     CZO
        LDX     NAAR
        LDA     BORD,X
        STA     STUK
        BNE     BIO
        CPY     NZET
        BEQ     BO
        LDA     MAXI
        CMP     NIVO
        BCS     BO
        INC     NZET
        LDA     WRDE
        CMP     ZWRD
        BMI     BJ
        STA     ZWRD
BJ      RTS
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
        JSR     PTCH
        NOP
        BNE     BIF
        CMP     TIMER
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
        JMP     MVDONE       ; VT100: WAS BRK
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
CALC    INC     NIVO
        JSR     QUICK
        NOP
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
BOJ     JSR     MOVE
BOK     PLA
        STA     EPS
        BIT     CZO
        BVS     BON
        LDA     ZWRD
        JMP     QCKII
        NOP
BOKII   LDX     VAN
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
        TXA                  ; VT100 FIX: EPS = 00 IS NO PAWN TO CAPTURE,
        BEQ     BL           ; WAS SEEN AS A1 (BLACK PAWN B2 TO EMPTY A1)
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
        JSR     MOVE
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
        JSR     MOVE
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
        STY     PROM         ; VT100 FIX: CASTLING IS NO PROMOTION
        LDA     #$40
        STA     VAN
        STA     NAAR
        ASL     NZET
        JSR     MOVE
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
        JSR     MOVE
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
        JSR     MOVE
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
; SUBROUTINE TO ENTER OPENINGS
; OPENINGS IN TABLE OTABI OTABII AND OTABD
;
;  PTR IS THE FIRST OF THE MOVES THAT CAN FOLLOW NOW , 00 = NO OPENING
;  SROPEN : LOOKS FOR THE MOVE OF THE PLAYER , THEN CHOOSES THE ANSWER
;  SRPICK : CHOOSES FROM THE MOVES AT PTR (VT100)
;
SRPICK  LDX     PTR          ; VT100
        BNE     OIII
        BEQ     OVI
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
        JMP     CALC         ;CONTINUE ORIGINAL ROUTINE
;
; SUBROUTINE QUICK
; SPEEDS UP CALCULATION
;
QUICK   JSR     TICK         ; VT100: SPINNER
        LDA     #$C0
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
RET     JMP     BOKII
JUMP    JMP     BBD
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
; TABLES OF THE MOVES OF THE PIECES
;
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
; TABLES WITH OPENINGS
; FROM DE 6502 KENNER, PAGES 59 - 61, COMPILED BY JOOP TERVOOREN
; THE 14 OPENINGS ARE WRITTEN OUT ON PAGE 62
;
; OTABI  : FROM SQUARE , HEX 00 - 3F
;          + 40 = LAST (OR ONLY) CHOICE IN A SERIES OF MOVES
; OTABII : TO SQUARE , HEX 00 - 3F
; OTABD  : INDEX OF THE NEXT MOVE , 00 = END OF OPENING
;
; FIX : FIRST BYTE WAS 00 , NOW 40 = END OF SERIES
;       AFTER THE OPENING ENDS PTR = 00. WITH 00 SROPEN THEN WENT ON
;       SEARCHING IN 01 - 04 , AND E.G. B2-B4 LATER IN THE GAME
;       WAS WRONGLY RECOGNISED AS AN OPENING MOVE (SEE ALSO PTR)
;
OTABI   .BYTE   $40          ; 00 START POSITION , FIX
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
OTABII  .BYTE   $85,$1C,$1B,$1A,$19,$24,$22,$2C,$15,$1B,$2A,$1B,$1A,$21,$1B,$22 ; 00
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
OTABD   .BYTE   $01,$05,$60,$98,$D1,$08,$3C,$4E,$0A,$0B,$0C,$0E,$0F,$10,$11,$12 ; 00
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
; END OF EXPANDED VERSION
;
; VARIABLE OF THE OPENINGS
;
PTR     .BYTE   $01
;
;***********************************************************************
;
;  VT100 DISPLAY ROUTINES
;
;  Screen layout (80x24), squares 5 columns x 2 rows, dark squares
;  filled with the checkerboard character of the DEC graphics, white
;  pieces reversed, the player's side at the bottom:
;
;      a    b    c    d    e    f    g    h       TKCHESS
;   8  R    N    B    Q    K    B    N    R   8   Theo Kortekaas
;                                                 Openings: J. Tervooren
;   7  P    P    P    P    P    P    P    P   7
;                                                 You   : White
;   ..                                            Piece : Pawn
;                                                 From  : e7
;   2  P    P    P    P    P    P    P    P   2   To    : e5
;
;   1  R    N    B    Q    K    B    N    R   1   Key   > _
;                                                 status
;      a    b    c    d    e    f    g    h       help lines
;
;***********************************************************************
;
;  SCRINI: clear the screen and draw everything that does not change
;
SCRINI  LDX     #SCLS-STRS   ;clear the screen
        JSR     PUTS
        JSR     PRTXT        ;texts
        LDY     #$00         ;row of squares 0-7
SI1     TYA
        ASL     A
        ADC     #BROW+1      ;second line of the squares, the first
        STA     CURY         ;is drawn by DRAWSQ
        LDA     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     #$00         ;column 0-7
        STA     IDX
SI2     TYA                  ;dark square: row + column odd
        EOR     IDX
        AND     #$01
        STA     SQ
        LDA     #' '         ;light square: spaces
        LDX     SQ
        BEQ     SI3
        LDX     #SGRAPH-STRS ;dark: checkerboard characters
        JSR     PUTS
        LDA     #'a'
SI3     LDX     #$05         ;5 wide
SI4     JSR     COUT
        DEX
        BNE     SI4
        LDA     SQ
        BEQ     SI5
        LDX     #SASCII-STRS
        JSR     PUTS
SI5     INC     IDX          ;next column
        LDA     IDX
        CMP     #$08
        BNE     SI2
        INY                  ;next row
        CPY     #$08
        BNE     SI1
        LDA     #$FF         ;shadow invalid: all squares
        LDX     #$3F         ;are drawn by SHOWBD
SI6     STA     SHADOW,X
        DEX
        BPL     SI6
        JMP     LABELS
;
;  SHOWBD: draw every square that differs from the shadow copy
;
SHOWBD  LDY     #$3F         ;64 squares on the screen
SB1     TYA
        EOR     VIEW         ;square of the chessboard
        TAX
        LDA     BORD,X
        CMP     SHADOW,Y     ;changed?
        BEQ     SB2
        STA     SHADOW,Y     ;yes: draw it
        STA     PIECE
        STY     IDX
        JSR     DRAWSQ
        LDY     IDX
SB2     DEY
        BPL     SB1
        RTS
;
;  DRAWSQ: draw the first line of screen square IDX with PIECE on it
;
DRAWSQ  LDA     IDX          ;row = BROW + 2 * row of squares
        LSR     A
        LSR     A
        LSR     A
        STA     SQ
        ASL     A
        ADC     #BROW
        STA     CURY
        LDA     IDX          ;column = BCOL + 5 * column of squares
        AND     #$07
        STA     CURX
        ASL     A
        ASL     A
        ADC     CURX
        ADC     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     IDX          ;dark square: row + column odd
        EOR     SQ
        AND     #$01
        BEQ     DS0
        LDX     #SGRAPH-STRS ;dark: checkerboard characters
        JSR     PUTS
        LDA     #'a'
        BNE     DS1
DS0     LDA     #' '
DS1     STA     TMP          ;the square's fill character
        JSR     COUT
        LDA     PIECE        ;empty?
        BEQ     DS4
        AND     #$40
        BNE     DS2
        LDX     #SREV-STRS   ;white: reversed
        JSR     PUTS
DS2     JSR     SPACE        ;piece, 3 wide
        LDA     PIECE
        AND     #$07
        TAX
        LDA     PTYPE,X
        JSR     COUT
        JSR     SPACE
        LDA     PIECE
        AND     #$40
        BNE     DS5
        LDX     #SNORM-STRS
        JSR     PUTS
        JMP     DS5
DS4     LDA     TMP
        JSR     COUT
        JSR     COUT
        JSR     COUT
DS5     LDA     TMP
        JSR     COUT
        CMP     #'a'         ;back to ASCII
        BNE     DS6
        LDX     #SASCII-STRS
        JMP     PUTS
DS6     RTS
;
;  UPDISP: show the piece, from and to square of the last move, or of
;  the move being typed
;
UPDISP  LDX     LPIEC
        LDA     ENTN
        BEQ     UD2
        LDX     #$FF         ;no piece
        CMP     #$02
        BCC     UD2
        LDX     #$00         ;piece on the from square
        JSR     TOSQ
        TAX
        LDA     BORD,X
        AND     #$07
        TAX
UD2     LDA     #ROWPC
        JSR     VALUE
        INX                  ;$FF: spaces
        TXA
        ASL     A            ;names are 6 long
        STA     TMP
        ASL     A
        ADC     TMP
        TAX
        LDY     #$06
UD3     LDA     PNAME,X
        JSR     COUT
        INX
        DEY
        BNE     UD3
        LDA     #ROWPC+1     ;from square
        JSR     VALUE
        LDY     #$00
        LDA     LFROM
        JSR     SHOWSQ
        LDA     #ROWPC+2     ;to square
        JSR     VALUE
        LDY     #$02
        LDA     LTO
;
;  SHOWSQ: while a move is being typed, show keys Y and Y+1 of it (a
;  space for one not typed yet), else square A, e.g. "e4", or spaces
;  when there is no move yet
;
SHOWSQ  LDX     ENTN
        BEQ     SS3
        JSR     SS1
        INY
SS1     CPY     ENTN
        BCS     SPACE
        LDA     ENTBUF,Y
        ORA     #$20         ;lower case
        JMP     COUT
SS3     LDX     LPIEC        ;no move yet?
        BPL     SQOUT
        JSR     SPACE
        JMP     SPACE
;
SPACE   LDA     #' '
        JMP     COUT
;
;  SQOUT: print square A as file letter and rank digit
;
SQOUT   PHA
        AND     #$07
        CLC
        ADC     #'a'
        JSR     COUT
        PLA
        LSR     A
        LSR     A
        LSR     A
        CLC
        ADC     #'1'
        JMP     COUT
;
;  VALUE: cursor to the value in row A of the panel, keeps X and Y
;
VALUE   STA     CURY
        LDA     #VALX
        STA     CURX
        JMP     GOTO
;
;  SHOWST: show the status text
;
SHOWST  LDA     #PCOL
        STA     CURX
        LDA     #ROWST
        STA     CURY
        JSR     GOTO
        LDX     STATUS
        LDY     #$18         ;24 long
ST1     LDA     STTAB,X
        BEQ     ST2
        INX
        BNE     ST3          ;(JMP)
ST2     LDA     #' '         ;fill up with spaces
ST3     JSR     COUT
        DEY
        BNE     ST1
        RTS
;
;  LABELS: draw the file letters, the rank digits and the colour of the
;  player
;
LABELS  LDA     #BROW-1      ;letters above
        JSR     LB1
        LDA     #BROW+16     ;and below the board
        JSR     LB1
        LDA     #BCOL-2      ;digits left
        JSR     LB4
        LDA     #BCOL+41     ;and right
        JSR     LB4
        LDA     #ROWYOU      ;colour
        JSR     VALUE
        LDX     #$00
        LDA     HUMC
        BEQ     LB0
        LDX     #$05
LB0     LDY     #$05
LB01    LDA     COLTXT,X
        JSR     COUT
        INX
        DEY
        BNE     LB01
        RTS
;
LB1     STA     CURY
        LDA     #BCOL+2
        STA     CURX
        LDY     #$00
LB2     JSR     GOTO
        TYA
        EOR     VIEW
        AND     #$07
        CLC
        ADC     #'a'
        JSR     COUT
        LDA     CURX
        CLC
        ADC     #$05
        STA     CURX
        INY
        CPY     #$08
        BNE     LB2
        RTS
;
LB4     STA     CURX
        LDA     #BROW
        STA     CURY
        LDY     #$00
LB5     JSR     GOTO
        TYA
        EOR     VIEW
        LSR     A
        LSR     A
        LSR     A
        CLC
        ADC     #'1'
        JSR     COUT
        INC     CURY
        INC     CURY
        TYA
        CLC
        ADC     #$08
        TAY
        CPY     #$40
        BNE     LB5
        RTS
;
;  BUSY: a dash at the key prompt and no cursor while thinking
;
BUSY    LDX     #SCUROF-STRS
        JSR     PUTS
        LDA     #ROWKEY
        JSR     VALUE
        LDA     #'-'
        JMP     COUT
;
;  TICK: called by QUICK at the start of every CALC, turns the spinner
;  once in 16 times at level 3. Keeps Y
;
TICK    LDA     NIVO
        CMP     #$03
        BNE     TI1
        INC     SPIN
        LDA     SPIN
        AND     #$0F
        BNE     TI1
        LDA     #ROWKEY
        JSR     VALUE
        LDA     SPIN         ;next spinner character
        LSR     A
        LSR     A
        LSR     A
        LSR     A
        AND     #$03
        TAX
        LDA     SPINCH,X
        JMP     COUT
TI1     RTS
;
;  KEYIN: wait for a key at the key prompt (the KIM-1 echoes it
;  there), convert lower case to upper case
;
KEYIN   LDA     #ROWKEY
        JSR     VALUE
        JSR     SPACE        ;clear the old key
        JSR     GOTO
        LDX     #SCURON-STRS ;your turn: show the cursor
        JSR     PUTS
        JSR     GETCH        ;get key
        AND     #$7F
        CMP     #'a'         ;lower case?
        BCC     KEYIN1
        AND     #$DF         ;to upper case
KEYIN1  RTS
;
;  GOTO: move the cursor to CURX, CURY: ESC [ row ; col H
;  keeps X and Y
;
GOTO    STX     SAVX
        LDA     #$1B         ;ESC
        JSR     COUT
        LDA     #'['
        JSR     COUT
        LDA     CURY
        JSR     DECOUT
        LDA     #$3B         ;";"
        JSR     COUT
        LDA     CURX
        JSR     DECOUT
        LDA     #'H'
        JSR     COUT
        LDX     SAVX
        RTS
;
;  DECOUT: print A (0-99) in decimal, no leading zero, changes X
;
DECOUT  LDX     #$2F         ;"0" - 1
        SEC
DEC1    INX                  ;count the tens
        SBC     #10
        BCS     DEC1
        ADC     #$3A         ;"0" + 10: units digit
        PHA
        TXA
        CMP     #'0'         ;no leading zero
        BEQ     DEC2
        JSR     COUT
DEC2    PLA
;
;  COUT: print A on the terminal with the KIM-1 OUTCH, keeps A, X, Y
;  (OUTCH changes A, X and Y)
;
COUT    PHA
        STX     IOX
        STY     IOY
        JSR     OUTCH
        LDX     IOX
        LDY     IOY
        PLA
        RTS
;
;  PUTS: print the string at STRS+X up to $00, changes X
;
PUTS    LDA     STRS,X
        BEQ     PUTS1
        JSR     COUT
        INX
        BNE     PUTS
PUTS1   RTS
;
;  PRTXT: print the texts in TEXTS: column, row, text, $00 ...
;  the table ends with $FF
;
PRTXT   LDA     #TEXTS&$FF
        STA     TXPTR
        LDA     #TEXTS/256
        STA     TXPTR+1
        LDY     #$00
PT1     LDA     (TXPTR),Y    ;column
        BMI     PT4          ;end of table
        STA     CURX
        JSR     INCPTR
        LDA     (TXPTR),Y    ;row
        STA     CURY
        JSR     INCPTR
        JSR     GOTO
PT2     LDA     (TXPTR),Y    ;text
        BEQ     PT3
        JSR     COUT
        JSR     INCPTR
        JMP     PT2
PT3     JSR     INCPTR       ;next line
        JMP     PT1
PT4     RTS
;
INCPTR  INC     TXPTR
        BNE     INCP1
        INC     TXPTR+1
INCP1   RTS
;
;***********************************************************************
;
;  TABLES VT100 VERSION
;
;***********************************************************************
;
;  pieces at the start, a to h
;
SETP    .BYTE   $04,$03,$05,$06,$02,$05,$03,$04
;
;  piece codes 0-6: letters and names (the first name is for no piece)
;
PTYPE   .TEXT   "PPKNRBQ"
PNAME   .TEXT   "      "
        .TEXT   "Pawn  "
        .TEXT   "Pawn  "
        .TEXT   "King  "
        .TEXT   "Knight"
        .TEXT   "Rook  "
        .TEXT   "Bishop"
        .TEXT   "Queen "
COLTXT  .TEXT   "WhiteBlack"
;
;  promotion keys, in the order of the piece codes 3-6
;
PROKEY  .TEXT   "NRBQ"
;
;  status texts
;
STTAB   .BYTE   0
STCHK   .TEXT   "Check"
        .BYTE   0
STLOS   .TEXT   "Checkmate, TKCHESS wins"
        .BYTE   0
STWIN   .TEXT   "Checkmate, you win"
        .BYTE   0
STPAT   .TEXT   "Stalemate, a draw"
        .BYTE   0
STILL   .TEXT   "Move not possible"
        .BYTE   0
STPRO   .TEXT   "Promote to Q, R, B or N"
        .BYTE   0
;
;  spinner: bar, slash, dash, backslash
;
SPINCH  .BYTE   $7C,$2F,$2D,$5C
;
;  VT100 sequences
;
STRS
SCLS    .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   $1B
        .TEXT   "[2J"
        .BYTE   0
SREV    .BYTE   $1B
        .TEXT   "[7m"
        .BYTE   0
SNORM   .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   0
SGRAPH  .BYTE   $1B          ;DEC graphics: "a" is a checkerboard
        .TEXT   "(0"
        .BYTE   0
SASCII  .BYTE   $1B          ;back to ASCII
        .TEXT   "(B"
        .BYTE   0
SCUROF  .BYTE   $1B          ;hide the cursor
        .TEXT   "[?25l"
        .BYTE   0
SCURON  .BYTE   $1B          ;show the cursor
        .TEXT   "[?25h"
        .BYTE   0
;
;  screen texts: column, row, text, $00 ... $FF
;
TEXTS   .BYTE   PCOL,2
        .TEXT   "TKCHESS"
        .BYTE   0
        .BYTE   PCOL,3
        .TEXT   "Theo Kortekaas"
        .BYTE   0
        .BYTE   PCOL,4
        .TEXT   "Openings: J. Tervooren"
        .BYTE   0
        .BYTE   PCOL,ROWYOU
        .TEXT   "You   :"
        .BYTE   0
        .BYTE   PCOL,ROWPC
        .TEXT   "Piece :"
        .BYTE   0
        .BYTE   PCOL,ROWPC+1
        .TEXT   "From  :"
        .BYTE   0
        .BYTE   PCOL,ROWPC+2
        .TEXT   "To    :"
        .BYTE   0
        .BYTE   PCOL,ROWKEY
        .TEXT   "Key   >"
        .BYTE   0
        .BYTE   PCOL,15
        .TEXT   "e2e4 RET  make your move"
        .BYTE   0
        .BYTE   PCOL,16
        .TEXT   "BS        back key"
        .BYTE   0
        .BYTE   PCOL,17
        .TEXT   "N         new game"
        .BYTE   0
        .BYTE   PCOL,18
        .TEXT   "S         swap sides"
        .BYTE   0
        .BYTE   PCOL,19
        .TEXT   "P         play my move"
        .BYTE   0
        .BYTE   PCOL,20
        .TEXT   "R         redraw"
        .BYTE   0
        .BYTE   PCOL,21
        .TEXT   "Q         quit"
        .BYTE   0
        .BYTE   $FF
;
;  shadow copy of the screen: what is drawn on each square
;
SHADOW  .BLOCK  64
;
        .END
