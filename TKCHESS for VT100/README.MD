# TKCHESSVT – how to use

TKCHESSVT is the KIM-1 chess program by Theo Kortekaas (KIM-Kenner 11), with the opening book by Joop Tervooren, on a VT100 terminal.

## What you need

- A KIM-1 with RAM from $2000 to $2E8D. The program also uses page zero $00–$7F and the stack.
- A VT100-compatible terminal of 80x24 on the KIM-1 TTY port. Dark squares are drawn in reverse video, so no DEC graphics are needed.

## Starting

![screenshot](TKCHESSVTscreen.png)

## Start

1. Put the KIM-1 in TTY mode and connect an 80x24 VT100 (or compatible) terminal.
2. Load `TKCHESSVT.pap` (RAM needed: $2000-$3FFF).
3. Start (`2000 G`).

The board appears with White at the bottom. You play White, and you move first.

## Making a move

- Type the from square and the to square, file first, for example `e2e4`, then press RETURN. TKCHESS answers with its own move.
- Upper and lower case both work.
- **BS** takes back the last key you typed.
- To castle, move the king two squares: `e1g1` or `e1c1`.
- When a pawn reaches the last rank, TKCHESS asks for the new piece. Press **Q**, **R**, **B** or **N**.

## Keys

| Key | Action |
|---|---|
| `e2e4` RETURN | make your move |
| BS | take back a key |
| N | new game, you play White |
| S | swap sides: TKCHESS takes over your pieces. As the first key of a new game, this gives you Black |
| P | TKCHESS plays your move, then its own |
| R | redraw the screen |
| Q | quit to the KIM-1 monitor |

## The screen

- **Board:** dark squares are solid (reverse video), each piece shows its colour and letter (e.g. WP, BK), and your own side is always at the bottom.
- **Piece, From, To:** the last move made, or the move you are typing.
- **Status line:** shows *Check*, *Checkmate*, *Stalemate* or *Move not possible*.
- **Thinking:** a turning spinner at the Key prompt means TKCHESS is calculating.

## Thinking time

- **Opening book:** the first moves come from Joop Tervooren's table and take about a second.
- **After the book:** on a 1 MHz KIM-1, TKCHESS usually takes 40 to 50 seconds per move, and sometimes several minutes in a complicated position.
