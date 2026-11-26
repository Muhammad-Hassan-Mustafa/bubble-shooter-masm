.386
.model flat, stdcall
option casemap:none
.stack 4096

INCLUDE gui.inc
INCLUDE config.inc

; ---- prototypes for procedures that take parameters ----
RandBelow    PROTO, n:DWORD
Frac         PROTO, valV:SDWORD, pct:SDWORD
LerpCh       PROTO, valA:SDWORD, valB:SDWORD, stepI:SDWORD, totalN:SDWORD
CellCenter   PROTO, rowIn:DWORD, colIn:DWORD
DiscOff      PROTO, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, offA:SDWORD, offB:SDWORD, offC:SDWORD, offD:SDWORD
DrawSphere   PROTO, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, rad:SDWORD, colorIn:DWORD
DrawBubble   PROTO, hdc:DWORD, pxc:SDWORD, pyc:SDWORD, colorIn:DWORD
DrawSpinMark PROTO, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, colorIn:DWORD, rotIn:DWORD
DrawLine     PROTO, hdc:DWORD, x1:SDWORD, y1:SDWORD, x2:SDWORD, y2:SDWORD, colorIn:DWORD, wid:DWORD
PutText      PROTO, hdc:DWORD, lpText:DWORD, tx:SDWORD, ty:SDWORD, tw:SDWORD, fmtBits:DWORD
RenderGame   PROTO, hdc:DWORD
DrawMenu     PROTO, hdc:DWORD
DrawPlay     PROTO, hdc:DWORD
FloodFill    PROTO, nSeeds:DWORD
FindMatches  PROTO, startIdx:DWORD
SnapToGrid   PROTO, px:SDWORD, py:SDWORD
CheckHit     PROTO, px:SDWORD, py:SDWORD
LandShot     PROTO, px:SDWORD, py:SDWORD
AimAtMouse   PROTO, aimX:SDWORD, aimY:SDWORD
StartLevel   PROTO, lvl:DWORD
SpawnBurst   PROTO, burstX:SDWORD, burstY:SDWORD, colorIn:DWORD
PlaySfx      PROTO, freqHz:DWORD, durMs:DWORD, prio:DWORD
PlayJingle   PROTO, kind:DWORD
ToLogical    PROTO, winX:SDWORD, winY:SDWORD
CalcOuterSize PROTO, pct:DWORD
SetWindowScale PROTO, hWin:DWORD, pct:DWORD

.data
; ---- strings ----
className   BYTE "BubbleShooterClass", 0
winTitle    BYTE "Bubble Shooter - MASM", 0
fontFace    BYTE "Segoe UI", 0
fmtScore    BYTE "Score:  %d", 0
fmtLevel    BYTE "Level:  %s   (%d colors)", 0
fmtInfo     BYTE "%d balls   /   %d colors", 0
txtTitle    BYTE "BUBBLE SHOOTER", 0
txtSub      BYTE "Select Difficulty", 0
txtMenuHint BYTE "Up / Down + Enter, or click      Esc: quit      F1-F5: window size", 0
txtNext     BYTE "NEXT", 0
txtWin      BYTE "YOU WIN!", 0
txtLose     BYTE "GAME OVER", 0
txtRetry    BYTE "Click or press R to retry      Esc: menu", 0
txtHelp1    BYTE "Aim: mouse / arrows      Shoot: click / space      Swap: right-click / C / up", 0
txtHelp2    BYTE "Esc: menu      1-5: level      PgUp / PgDn: harder / easier      F1-F5: window size      M: sound", 0
nmL1        BYTE "EASY", 0
nmL2        BYTE "MEDIUM", 0
nmL3        BYTE "HARD", 0
nmL4        BYTE "EXPERT", 0
nmL5        BYTE "INSANE", 0

; ---- level table (from config.inc) ----
LvlCols     DWORD LV1_COLS, LV2_COLS, LV3_COLS, LV4_COLS, LV5_COLS
LvlColors   DWORD LV1_COLORS, LV2_COLORS, LV3_COLORS, LV4_COLORS, LV5_COLORS
LvlRows     DWORD LV1_ROWS, LV2_ROWS, LV3_ROWS, LV4_ROWS, LV5_ROWS
LvlNameTbl  DWORD OFFSET nmL1, OFFSET nmL2, OFFSET nmL3, OFFSET nmL4, OFFSET nmL5
PresetPct   DWORD 50, 75, 100, 125          ; F1..F4 window-size presets (%)

; ---- window / view ----
hInstance   DWORD ?
hMainWnd    DWORD ?
tickCount   DWORD 0
gClientW    DWORD SCREEN_W
gClientH    DWORD SCREEN_H
viewX       SDWORD 0
viewY       SDWORD 0
viewW       SDWORD SCREEN_W
viewH       SDWORD SCREEN_H
lgX         SDWORD 0                    ; mouse position in game pixels
lgY         SDWORD 0
menuSel     DWORD 0

; ---- per-level geometry (set by StartLevel) ----
gLevel      DWORD 0
gCols       DWORD 8
gRows       DWORD 9
gCells      DWORD 72
gColors     DWORD 3
gStartRows  DWORD 4
gD          DWORD 90                    ; bubble diameter in game pixels
gR          DWORD 45                    ; radius
gRowH       DWORD 78                    ; vertical spacing
gHit2       DWORD 6561                  ; collision distance squared
gMinXFP     SDWORD 0                    ; wall limits for bubble centres (8.8 fixed)
gMaxXFP     SDWORD 0

; ---- board data ----
Grid        BYTE MAX_CELLS DUP(0)       ; 0 = empty, 1..8 = colour
Visited     BYTE MAX_CELLS DUP(0)
FillStack   DWORD MAX_CELLS DUP(0)
fillColor   DWORD 0                     ; 0 = match any colour
fillCount   DWORD 0

; ---- falling bubbles (indexed by the cell they came from) ----
FallColor   BYTE MAX_CELLS DUP(0)       ; 0 = inactive
FallBnc     BYTE MAX_CELLS DUP(0)       ; bounce count
FallX       SDWORD MAX_CELLS DUP(0)     ; 8.8 fixed point
FallY       SDWORD MAX_CELLS DUP(0)
FallVX      SDWORD MAX_CELLS DUP(0)
FallVY      SDWORD MAX_CELLS DUP(0)
FallRot     SDWORD MAX_CELLS DUP(0)     ; spin angle, 0..575 (36 steps of 16)
FallW       SDWORD MAX_CELLS DUP(0)     ; spin speed

; ---- particles (pop bursts) ----
PartLife    DWORD MAX_PART DUP(0)
PartColor   DWORD MAX_PART DUP(0)
PartX       SDWORD MAX_PART DUP(0)
PartY       SDWORD MAX_PART DUP(0)
PartVX      SDWORD MAX_PART DUP(0)
PartVY      SDWORD MAX_PART DUP(0)
partNext    DWORD 0

; ---- game variables ----
aimIdx      DWORD AIM_START
curColor    DWORD 1
nextColor   DWORD 2
shotX       SDWORD 0                    ; 8.8 fixed point
shotY       SDWORD 0
shotVX      SDWORD 0
shotVY      SDWORD 0
score       DWORD 0
gameState   DWORD STATE_MENU

; ---- sound ----
sndOn       DWORD 1
sndLast     DWORD 0
sndSlot     DWORD 0
SndParams   DWORD 16 DUP(0)

; ---- graphics objects ----
hMemDC      DWORD 0                     ; back buffer (SCREEN_W x SCREEN_H)
hMemBmp     DWORD 0
hBgDC       DWORD 0                     ; pre-drawn background
hBgBmp      DWORD 0
BrushBase   DWORD 9 DUP(0)
BrushDark   DWORD 9 DUP(0)
BrushLight  DWORD 9 DUP(0)
nullPen     DWORD 0
whiteBrush  DWORD 0
blackBrush  DWORD 0
panelBrush  DWORD 0
hiBrush     DWORD 0
dimBrush    DWORD 0
hFontTitle  DWORD 0
hFontMenu   DWORD 0
hFontMid    DWORD 0
hFontSmall  DWORD 0

; colours are 00BBGGRR; index 0 unused
ColBase  DWORD 0, 003030E0h, 00E06030h, 0030B030h, 0020D0F0h, 00D040A0h, 002080F0h, 00D0C820h, 00B060F0h
ColDark  DWORD 0, 00101080h, 00802810h, 00106010h, 00007890h, 00801858h, 00004090h, 00787008h, 00602090h
ColLight DWORD 0, 008080FFh, 00FFB090h, 0090F090h, 0090F5FFh, 00FFA0E0h, 0080C0FFh, 00FFF490h, 00DCA8FFh

; ---- angle tables for aiming: index 0..30 = 15..165 degrees, value = cos/sin * 2560 ----
CosTable SDWORD  2473,  2406,  2320,  2217,  2097,  1961,  1810,  1646,  1468,  1280
         SDWORD  1082,   876,   663,   445,   223,     0,  -223,  -445,  -663,  -876
         SDWORD -1082, -1280, -1468, -1646, -1810, -1961, -2097, -2217, -2320, -2406
         SDWORD -2473
SinTable SDWORD   663,   876,  1082,  1280,  1468,  1646,  1810,  1961,  2097,  2217
         SDWORD  2320,  2406,  2473,  2521,  2550,  2560,  2550,  2521,  2473,  2406
         SDWORD  2320,  2217,  2097,  1961,  1810,  1646,  1468,  1280,  1082,   876
         SDWORD   663

; ---- full-circle tables for spin: index = degrees / 10, value = cos/sin * 256 ----
Cos36 SDWORD  256,  252,  241,  222,  196,  165,  128,   88,   44,    0
      SDWORD  -44,  -88, -128, -165, -196, -222, -241, -252, -256, -252
      SDWORD -241, -222, -196, -165, -128,  -88,  -44,    0,   44,   88
      SDWORD  128,  165,  196,  222,  241,  252
Sin36 SDWORD    0,   44,   88,  128,  165,  196,  222,  241,  252,  256
      SDWORD  252,  241,  222,  196,  165,  128,   88,   44,    0,  -44
      SDWORD  -88, -128, -165, -196, -222, -241, -252, -256, -252, -241
      SDWORD -222, -196, -165, -128,  -88,  -44

; ---- hex-grid neighbours as (row delta, col delta) pairs ----
NbrEven SDWORD  0,-1,   0, 1,  -1,-1,  -1, 0,   1,-1,   1, 0
NbrOdd  SDWORD  0,-1,   0, 1,  -1, 0,  -1, 1,   1, 0,   1, 1

.code

;============================================================
; MODULE: small helpers
;============================================================

; RandBelow - random number 0..n-1 in EAX (Irvine32 RandomRange)
RandBelow PROC, n:DWORD
    mov eax, n
    call RandomRange
    ret
RandBelow ENDP

; Frac - EAX = valV * pct / 100 (signed)
Frac PROC, valV:SDWORD, pct:SDWORD
    mov eax, valV
    imul eax, pct
    cdq
    mov ecx, 100
    idiv ecx
    ret
Frac ENDP

; LerpCh - EAX = valA + (valB - valA) * stepI / totalN
LerpCh PROC, valA:SDWORD, valB:SDWORD, stepI:SDWORD, totalN:SDWORD
    mov eax, valB
    sub eax, valA
    imul eax, stepI
    cdq
    idiv totalN
    add eax, valA
    ret
LerpCh ENDP

; CellCenter - pixel centre of a grid cell. Returns EAX = x, EDX = y.
; Odd rows are shifted right by one radius (hex layout).
CellCenter PROC USES ecx, rowIn:DWORD, colIn:DWORD
    mov eax, colIn
    imul eax, gD
    add eax, gR
    mov ecx, rowIn
    and ecx, 1
    imul ecx, gR
    add eax, ecx
    mov edx, rowIn
    imul edx, gRowH
    add edx, gR
    ret
CellCenter ENDP

; ClearVisited - zero the Visited array
ClearVisited PROC USES edi
    cld
    mov edi, OFFSET Visited
    mov ecx, MAX_CELLS
    xor eax, eax
    rep stosb
    ret
ClearVisited ENDP

;============================================================
; MODULE: sound (Beep runs on a short-lived thread so the game never stalls)
;============================================================
SoundThread PROC USES esi, lpParam:DWORD
    mov esi, lpParam
    INVOKE Beep, DWORD PTR [esi], DWORD PTR [esi + 4]
    xor eax, eax
    ret
SoundThread ENDP

WinThread PROC, lpParam:DWORD
    INVOKE Beep, 659, 120
    INVOKE Beep, 784, 120
    INVOKE Beep, 988, 120
    INVOKE Beep, 1319, 320
    xor eax, eax
    ret
WinThread ENDP

LoseThread PROC, lpParam:DWORD
    INVOKE Beep, 392, 200
    INVOKE Beep, 349, 200
    INVOKE Beep, 294, 200
    INVOKE Beep, 196, 500
    xor eax, eax
    ret
LoseThread ENDP

; PlaySfx - prio 0 sounds are skipped if another sound just played
PlaySfx PROC USES ebx, freqHz:DWORD, durMs:DWORD, prio:DWORD
    cmp sndOn, 0
    je  PS_Done
    cmp prio, 0
    jne PS_Go
    mov eax, tickCount
    sub eax, sndLast
    cmp eax, 3
    jb  PS_Done
PS_Go:
    mov eax, tickCount
    mov sndLast, eax
    mov ebx, sndSlot
    mov eax, ebx
    inc eax
    and eax, 7
    mov sndSlot, eax
    shl ebx, 3                          ; 8 bytes per slot
    mov eax, freqHz
    mov SndParams[ebx], eax
    mov eax, durMs
    mov SndParams[ebx + 4], eax
    lea ebx, SndParams[ebx]
    INVOKE CreateThread, NULL, 0, OFFSET SoundThread, ebx, 0, NULL
    INVOKE CloseHandle, eax
PS_Done:
    ret
PlaySfx ENDP

; PlayJingle - kind 0 = win tune, 1 = lose tune
PlayJingle PROC USES ebx, kind:DWORD
    cmp sndOn, 0
    je  PJ_Done
    mov ebx, OFFSET WinThread
    cmp kind, 0
    je  PJ_Go
    mov ebx, OFFSET LoseThread
PJ_Go:
    INVOKE CreateThread, NULL, 0, ebx, NULL, 0, NULL
    INVOKE CloseHandle, eax
PJ_Done:
    ret
PlayJingle ENDP

;============================================================
; MODULE: level setup / game initialisation
;============================================================

; PickColor - random colour 1..gColors, preferring colours still on the board.
; Returns: EAX
PickColor PROC USES ebx esi
    LOCAL colorMask:DWORD
    mov colorMask, 0
    xor esi, esi
PC_Scan:
    movzx ecx, Grid[esi]
    cmp ecx, 0
    je  PC_Next
    mov eax, 1
    shl eax, cl
    or  colorMask, eax
PC_Next:
    inc esi
    cmp esi, gCells
    jb  PC_Scan
PC_Try:
    INVOKE RandBelow, gColors
    inc eax                         ; 1..gColors
    cmp colorMask, 0
    je  PC_Done                     ; empty board: anything goes
    mov ecx, eax
    mov ebx, 1
    shl ebx, cl
    test ebx, colorMask
    jz  PC_Try                      ; colour not on board: roll again
PC_Done:
    ret
PickColor ENDP

; GenerateGrid - fill gStartRows rows with random bubbles (with some clustering)
GenerateGrid PROC USES ebx esi edi
    xor esi, esi                    ; row
GG_Row:
    xor edi, edi                    ; col
GG_Col:
    cmp edi, 0
    je  GG_Rand
    INVOKE RandBelow, 100
    cmp eax, CLUSTER_PCT
    jae GG_Rand
    mov eax, esi
    imul eax, gCols
    add eax, edi
    movzx ebx, Grid[eax - 1]        ; copy left neighbour
    jmp GG_Store
GG_Rand:
    INVOKE RandBelow, gColors
    inc eax
    mov ebx, eax
GG_Store:
    mov eax, esi
    imul eax, gCols
    add eax, edi
    mov Grid[eax], bl
    inc edi
    cmp edi, gCols
    jb  GG_Col
    inc esi
    cmp esi, gStartRows
    jb  GG_Row
    ret
GenerateGrid ENDP

; InitGame - clear the board and start a fresh round with the current geometry
InitGame PROC USES edi
    cld
    mov edi, OFFSET Grid
    mov ecx, MAX_CELLS
    xor eax, eax
    rep stosb
    mov edi, OFFSET FallColor
    mov ecx, MAX_CELLS
    xor eax, eax
    rep stosb
    mov edi, OFFSET PartLife
    mov ecx, MAX_PART
    xor eax, eax
    rep stosd
    call GenerateGrid
    mov score, 0
    mov aimIdx, AIM_START
    call PickColor
    mov curColor, eax
    call PickColor
    mov nextColor, eax
    mov gameState, STATE_AIMING
    ret
InitGame ENDP

; StartLevel - read the level table, work out bubble size and board size, start
; Bubble diameter D is chosen so gCols bubbles (plus a half-bubble for the
; odd-row shift) fill SCREEN_W exactly:  D = 2*SCREEN_W / (2*cols + 1)
StartLevel PROC USES ebx, lvl:DWORD
    mov eax, lvl
    cmp eax, NUM_LEVELS
    jb  SL_Ok
    xor eax, eax
SL_Ok:
    mov gLevel, eax
    mov ebx, eax
    mov eax, LvlCols[ebx * 4]
    cmp eax, MAX_COLS
    jbe SL_C1
    mov eax, MAX_COLS
SL_C1:
    mov gCols, eax
    mov eax, LvlColors[ebx * 4]
    cmp eax, MAX_COLORS
    jbe SL_C2
    mov eax, MAX_COLORS
SL_C2:
    mov gColors, eax
    mov eax, LvlRows[ebx * 4]
    mov gStartRows, eax
    ; bubble diameter / radius / row spacing
    mov eax, 2 * SCREEN_W
    mov ecx, gCols
    shl ecx, 1
    inc ecx
    xor edx, edx
    div ecx
    mov gD, eax
    shr eax, 1
    mov gR, eax
    mov eax, gD
    imul eax, 866
    xor edx, edx
    mov ecx, 1000
    div ecx
    mov gRowH, eax
    ; number of rows that fit above the bottom panel
    mov eax, SCREEN_H - PANEL_H
    sub eax, gD
    xor edx, edx
    div gRowH
    inc eax
    cmp eax, MAX_ROWS
    jbe SL_R
    mov eax, MAX_ROWS
SL_R:
    mov gRows, eax
    imul eax, gCols
    mov gCells, eax
    ; always leave at least 3 empty rows
    mov eax, gRows
    sub eax, 3
    cmp gStartRows, eax
    jbe SL_SR
    mov gStartRows, eax
SL_SR:
    ; collision distance (0.9 * D) squared
    mov eax, gD
    imul eax, 9
    xor edx, edx
    mov ecx, 10
    div ecx
    imul eax, eax
    mov gHit2, eax
    ; wall limits for bubble centres, 8.8 fixed point
    mov eax, gR
    shl eax, 8
    mov gMinXFP, eax
    mov eax, gCols
    imul eax, gD
    shl eax, 8
    mov gMaxXFP, eax
    call InitGame
    ret
StartLevel ENDP

;============================================================
; MODULE: graphics resources
;============================================================

; PaintBackground - pre-draw the gradient and bottom panel into hBgDC (once)
PaintBackground PROC USES ebx esi edi
    LOCAL rc:RECT
    xor esi, esi                    ; y
PB_Loop:
    INVOKE LerpCh, 10, 38, esi, SCREEN_H
    mov ebx, eax                    ; red
    INVOKE LerpCh, 18, 22, esi, SCREEN_H
    shl eax, 8
    or  ebx, eax                    ; + green
    INVOKE LerpCh, 40, 70, esi, SCREEN_H
    shl eax, 16
    or  ebx, eax                    ; + blue
    INVOKE CreateSolidBrush, ebx
    mov edi, eax
    mov rc.left, 0
    mov rc.top, esi
    mov rc.right, SCREEN_W
    mov eax, esi
    add eax, 4
    mov rc.bottom, eax
    INVOKE FillRect, hBgDC, ADDR rc, edi
    INVOKE DeleteObject, edi
    add esi, 4
    cmp esi, SCREEN_H
    jb  PB_Loop
    mov rc.left, 0
    mov rc.top, SCREEN_H - PANEL_H
    mov rc.right, SCREEN_W
    mov rc.bottom, SCREEN_H
    INVOKE FillRect, hBgDC, ADDR rc, panelBrush
    INVOKE DrawLine, hBgDC, 0, SCREEN_H - PANEL_H, SCREEN_W, SCREEN_H - PANEL_H, 00805030h, 3
    ret
PaintBackground ENDP

; InitGraphics - back buffers, brushes, fonts (created once)
InitGraphics PROC USES esi
    LOCAL hScr:DWORD
    INVOKE GetDC, NULL
    mov hScr, eax
    INVOKE CreateCompatibleDC, hScr
    mov hMemDC, eax
    INVOKE CreateCompatibleBitmap, hScr, SCREEN_W, SCREEN_H
    mov hMemBmp, eax
    INVOKE SelectObject, hMemDC, hMemBmp
    INVOKE CreateCompatibleDC, hScr
    mov hBgDC, eax
    INVOKE CreateCompatibleBitmap, hScr, SCREEN_W, SCREEN_H
    mov hBgBmp, eax
    INVOKE SelectObject, hBgDC, hBgBmp
    INVOKE ReleaseDC, NULL, hScr

    mov esi, 1
IG_Loop:
    INVOKE CreateSolidBrush, ColBase[esi * 4]
    mov BrushBase[esi * 4], eax
    INVOKE CreateSolidBrush, ColDark[esi * 4]
    mov BrushDark[esi * 4], eax
    INVOKE CreateSolidBrush, ColLight[esi * 4]
    mov BrushLight[esi * 4], eax
    inc esi
    cmp esi, MAX_COLORS
    jbe IG_Loop

    INVOKE GetStockObject, NULL_PEN
    mov nullPen, eax
    INVOKE GetStockObject, WHITE_BRUSH
    mov whiteBrush, eax
    INVOKE GetStockObject, BLACK_BRUSH
    mov blackBrush, eax
    INVOKE CreateSolidBrush, 00301810h
    mov panelBrush, eax
    INVOKE CreateSolidBrush, 00A06030h
    mov hiBrush, eax
    INVOKE CreateSolidBrush, 00402820h
    mov dimBrush, eax

    INVOKE CreateFontA, -76, 0, 0, 0, 800, 0, 0, 0, 1, 0, 0, 4, 0, OFFSET fontFace
    mov hFontTitle, eax
    INVOKE CreateFontA, -34, 0, 0, 0, 700, 0, 0, 0, 1, 0, 0, 4, 0, OFFSET fontFace
    mov hFontMenu, eax
    INVOKE CreateFontA, -22, 0, 0, 0, 500, 0, 0, 0, 1, 0, 0, 4, 0, OFFSET fontFace
    mov hFontMid, eax
    INVOKE CreateFontA, -15, 0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 4, 0, OFFSET fontFace
    mov hFontSmall, eax

    call PaintBackground
    ret
InitGraphics ENDP

;============================================================
; MODULE: window sizing and mouse mapping
;============================================================

; ComputeView - letterbox rectangle (viewX/Y/W/H) that keeps the game's shape
ComputeView PROC 
    mov eax, gClientW
    imul eax, SCREEN_H
    mov ecx, gClientH
    imul ecx, SCREEN_W
    cmp eax, ecx
    jg  CV_Wide
    mov eax, gClientW               ; fit to width
    mov viewW, eax
    imul eax, SCREEN_H
    xor edx, edx
    mov ecx, SCREEN_W
    div ecx
    mov viewH, eax
    jmp CV_Center
CV_Wide:
    mov eax, gClientH               ; fit to height
    mov viewH, eax
    imul eax, SCREEN_W
    xor edx, edx
    mov ecx, SCREEN_H
    div ecx
    mov viewW, eax
CV_Center:
    mov eax, gClientW
    sub eax, viewW
    shr eax, 1
    mov viewX, eax
    mov eax, gClientH
    sub eax, viewH
    shr eax, 1
    mov viewY, eax
    ret
ComputeView ENDP

; ToLogical - window pixel -> game pixel (lgX, lgY)
ToLogical PROC, winX:SDWORD, winY:SDWORD
    cmp viewW, 0
    je  TL_Zero
    cmp viewH, 0
    je  TL_Zero
    mov eax, winX
    sub eax, viewX
    imul eax, SCREEN_W
    cdq
    idiv viewW
    mov lgX, eax
    mov eax, winY
    sub eax, viewY
    imul eax, SCREEN_H
    cdq
    idiv viewH
    mov lgY, eax
    ret
TL_Zero:
    mov lgX, 0
    mov lgY, 0
    ret
ToLogical ENDP

; CalcOuterSize - window size (EAX = width, EDX = height) whose client area is
; pct % of the game size, capped so it fits on the monitor
CalcOuterSize PROC, pct:DWORD
    LOCAL rc:RECT
    LOCAL cliW:DWORD, cliH:DWORD
    mov eax, SCREEN_H
    imul eax, pct
    xor edx, edx
    mov ecx, 100
    div ecx
    mov cliH, eax
    INVOKE GetSystemMetrics, 1              ; SM_CYSCREEN
    imul eax, 88
    xor edx, edx
    mov ecx, 100
    div ecx                                 ; EAX = 88 % of screen height
    cmp cliH, eax
    jbe CO_Fits
    mov cliH, eax
CO_Fits:
    mov eax, cliH
    imul eax, SCREEN_W
    xor edx, edx
    mov ecx, SCREEN_H
    div ecx
    mov cliW, eax
    mov rc.left, 0
    mov rc.top, 0
    mov eax, cliW
    mov rc.right, eax
    mov eax, cliH
    mov rc.bottom, eax
    INVOKE AdjustWindowRect, ADDR rc, WINDOW_STYLE, FALSE
    mov eax, rc.right
    sub eax, rc.left
    mov edx, rc.bottom
    sub edx, rc.top
    ret
CalcOuterSize ENDP

; SetWindowScale - resize the window to pct % (F1..F4)
SetWindowScale PROC, hWin:DWORD, pct:DWORD
    INVOKE ShowWindow, hWin, SW_RESTORE
    INVOKE CalcOuterSize, pct
    INVOKE SetWindowPos, hWin, NULL, 0, 0, eax, edx, SWP_NOMOVE OR SWP_NOZORDER
    ret
SetWindowScale ENDP

;============================================================
; MODULE: input actions
;============================================================

; SwapBubbles - exchange current and next colours (only while aiming)
SwapBubbles PROC
    cmp gameState, STATE_AIMING
    jne SW_Done
    mov eax, curColor
    xchg eax, nextColor
    mov curColor, eax
SW_Done:
    ret
SwapBubbles ENDP

; Shoot - launch the current bubble along the aim angle
; Table values are cos/sin * 10 px * 256, so velocity per substep =
; table * SPEED_PX / (10 * SUBSTEPS)
Shoot PROC USES ebx
    cmp gameState, STATE_AIMING
    jne SH_Done
    mov ecx, aimIdx
    mov ebx, 10 * SUBSTEPS
    mov eax, CosTable[ecx * 4]
    imul eax, SPEED_PX
    cdq
    idiv ebx
    mov shotVX, eax
    mov eax, SinTable[ecx * 4]
    imul eax, SPEED_PX
    cdq
    idiv ebx
    neg eax                         ; screen Y grows downward
    mov shotVY, eax
    mov shotX, SHOOT_X * 256
    mov shotY, SHOOT_Y * 256
    mov gameState, STATE_FLYING
    INVOKE PlaySfx, 700, 25, 1
SH_Done:
    ret
Shoot ENDP

; AimAtMouse - pick the table angle that best matches the cursor direction.
; |dx*sin(a) - dy*cos(a)| is smallest when angle a points at the cursor.
AimAtMouse PROC USES ebx esi, aimX:SDWORD, aimY:SDWORD
    LOCAL ddx:SDWORD, ddy:SDWORD, best:DWORD, bestI:DWORD
    cmp gameState, STATE_AIMING
    jne AM_Done
    mov eax, aimX
    sub eax, SHOOT_X
    mov ddx, eax
    mov eax, SHOOT_Y
    sub eax, aimY
    mov ddy, eax
    cmp eax, 0
    jg  AM_Search
    cmp ddx, 0                      ; cursor level with / below shooter:
    jge AM_Right                    ; clamp to the nearest end stop
    mov aimIdx, MAX_AIM
    jmp AM_Done
AM_Right:
    mov aimIdx, 0
    jmp AM_Done
AM_Search:
    mov best, 7FFFFFFFh
    mov bestI, 0
    xor esi, esi
AM_Loop:
    mov eax, ddx
    imul eax, SinTable[esi * 4]
    mov ebx, ddy
    imul ebx, CosTable[esi * 4]
    sub eax, ebx
    cdq                             ; absolute value of EAX
    xor eax, edx
    sub eax, edx
    cmp eax, best
    jge AM_Next
    mov best, eax
    mov bestI, esi
AM_Next:
    inc esi
    cmp esi, NUM_ANGLES
    jb  AM_Loop
    mov eax, bestI
    mov aimIdx, eax
AM_Done:
    ret
AimAtMouse ENDP

; HandleKeys - held arrow keys rotate the aim (called every tick while aiming)
HandleKeys PROC
    test tickCount, 1               ; every 2nd tick = ~30 steps/second
    jnz HK_Done
    INVOKE GetForegroundWindow
    cmp eax, hMainWnd
    jne HK_Done                     ; ignore keys when another window is active
    INVOKE GetAsyncKeyState, VK_LEFT
    test ax, 8000h
    jz  HK_NoLeft
    cmp aimIdx, MAX_AIM
    jae HK_NoLeft
    inc aimIdx
HK_NoLeft:
    INVOKE GetAsyncKeyState, VK_RIGHT
    test ax, 8000h
    jz  HK_Done
    cmp aimIdx, 0
    jbe HK_Done
    dec aimIdx
HK_Done:
    ret
HandleKeys ENDP

; MenuHover - if the mouse (lgX, lgY) is over a menu item, select it. EAX = 1 if so
MenuHover PROC
    cmp lgX, MENU_X0
    jl  MH_No
    cmp lgX, SCREEN_W - MENU_X0
    jge MH_No
    mov eax, lgY
    sub eax, MENU_Y0
    js  MH_No
    xor edx, edx
    mov ecx, MENU_ITEM_H
    div ecx
    cmp eax, NUM_LEVELS
    jae MH_No
    mov menuSel, eax
    mov eax, 1
    ret
MH_No:
    xor eax, eax
    ret
MenuHover ENDP

;============================================================
; MODULE: particles (pop bursts)
;============================================================

; SpawnBurst - throw PART_PER_POP glossy fragments out of (burstX, burstY)
SpawnBurst PROC USES ebx esi edi, burstX:SDWORD, burstY:SDWORD, colorIn:DWORD
    mov edi, PART_PER_POP
SB_Loop:
    mov esi, partNext
    mov PartLife[esi * 4], PART_LIFE
    mov eax, burstX
    shl eax, 8
    mov PartX[esi * 4], eax
    mov eax, burstY
    shl eax, 8
    mov PartY[esi * 4], eax
    mov eax, colorIn
    mov PartColor[esi * 4], eax
    mov ebx, gR                     ; speed range grows with bubble size
    shr ebx, 2
    add ebx, 3
    lea eax, [ebx * 2 + 1]
    INVOKE RandBelow, eax
    sub eax, ebx
    shl eax, 8
    mov PartVX[esi * 4], eax
    lea eax, [ebx * 2 + 1]
    INVOKE RandBelow, eax
    sub eax, ebx
    sub eax, 2                      ; slight upward bias
    shl eax, 8
    mov PartVY[esi * 4], eax
    inc esi                         ; ring buffer: reuse oldest slot
    cmp esi, MAX_PART
    jb  SB_Ok
    xor esi, esi
SB_Ok:
    mov partNext, esi
    dec edi
    jnz SB_Loop
    ret
SpawnBurst ENDP

UpdateParticles PROC USES esi
    xor esi, esi
UP_Loop:
    cmp PartLife[esi * 4], 0
    je  UP_Next
    dec PartLife[esi * 4]
    mov eax, PartVX[esi * 4]
    add PartX[esi * 4], eax
    add PartVY[esi * 4], PART_GRAV
    mov eax, PartVY[esi * 4]
    add PartY[esi * 4], eax
UP_Next:
    inc esi
    cmp esi, MAX_PART
    jb  UP_Loop
    ret
UpdateParticles ENDP

;============================================================
; MODULE: flood fill, matching, falling
;============================================================

; FloodFill - spreads from the seeds already on FillStack.
; nSeeds = number of seeds on FillStack (already marked Visited).
; fillColor = colour to match, or 0 for "any bubble".
FloodFill PROC USES ebx esi edi, nSeeds:DWORD
    LOCAL row0:DWORD, col0:DWORD
    mov ebx, nSeeds                 ; EBX = stack size
FF_Loop:
    cmp ebx, 0
    je  FF_Done
    dec ebx
    mov eax, FillStack[ebx * 4]     ; pop a cell index
    xor edx, edx
    div gCols                       ; EAX = row, EDX = col
    mov row0, eax
    mov col0, edx
    mov esi, OFFSET NbrEven
    test eax, 1
    jz  FF_Even
    mov esi, OFFSET NbrOdd
FF_Even:
    mov edi, 6                      ; six neighbours
FF_Nbr:
    mov eax, row0
    add eax, [esi]
    js  FF_Skip                     ; negative row
    cmp eax, gRows
    jge FF_Skip
    mov edx, col0
    add edx, [esi + 4]
    js  FF_Skip                     ; negative column
    cmp edx, gCols
    jge FF_Skip
    imul eax, gCols
    add eax, edx                    ; EAX = neighbour index
    cmp Visited[eax], 0
    jne FF_Skip
    movzx ecx, Grid[eax]
    cmp ecx, 0
    je  FF_Skip                     ; empty cell
    cmp fillColor, 0
    je  FF_Take                     ; any colour accepted
    cmp ecx, fillColor
    jne FF_Skip
FF_Take:
    mov Visited[eax], 1
    mov FillStack[ebx * 4], eax     ; push
    inc ebx
    inc fillCount
FF_Skip:
    add esi, 8
    dec edi
    jnz FF_Nbr
    jmp FF_Loop
FF_Done:
    ret
FloodFill ENDP

; FindMatches - flood fill same-coloured bubbles from startIdx; pop if >= 3
FindMatches PROC USES ebx esi, startIdx:DWORD
    call ClearVisited
    mov ebx, startIdx
    movzx eax, Grid[ebx]
    mov fillColor, eax
    mov Visited[ebx], 1
    mov FillStack[0], ebx
    mov fillCount, 1
    INVOKE FloodFill, 1
    cmp fillCount, 3
    jb  FM_Done
    xor esi, esi
FM_Rm:
    cmp Visited[esi], 0
    je  FM_Next
    mov eax, esi                    ; index -> row, col
    xor edx, edx
    div gCols
    INVOKE CellCenter, eax, edx
    movzx ecx, Grid[esi]
    INVOKE SpawnBurst, eax, edx, ecx
    mov Grid[esi], 0
FM_Next:
    inc esi
    cmp esi, gCells
    jb  FM_Rm
    mov eax, fillCount
    imul eax, POINTS_MATCH
    add score, eax
    mov eax, fillCount              ; bigger groups = higher pitch
    cmp eax, 10
    jbe FM_Pitch
    mov eax, 10
FM_Pitch:
    imul eax, 40
    add eax, 500
    INVOKE PlaySfx, eax, 70, 1
FM_Done:
    ret
FindMatches ENDP

; DropFloating - flood fill (any colour) from every bubble in row 0.
; Occupied cells that were not reached are unsupported: they start to fall.
DropFloating PROC USES ebx esi edi
    call ClearVisited
    xor ebx, ebx                    ; number of seeds
    mov fillColor, 0
    mov fillCount, 0
    xor esi, esi
DF_Seed:
    cmp Grid[esi], 0
    je  DF_NS
    mov Visited[esi], 1
    mov FillStack[ebx * 4], esi
    inc ebx
DF_NS:
    inc esi
    cmp esi, gCols
    jb  DF_Seed
    INVOKE FloodFill, ebx
    xor esi, esi
    xor edi, edi                    ; count of dropped bubbles
DF_Chk:
    cmp Grid[esi], 0
    je  DF_Next
    cmp Visited[esi], 0
    jne DF_Next
    mov eax, esi                    ; unsupported: index -> row, col
    xor edx, edx
    div gCols
    INVOKE CellCenter, eax, edx
    shl eax, 8                      ; fixed point
    mov FallX[esi * 4], eax
    shl edx, 8
    mov FallY[esi * 4], edx
    INVOKE RandBelow, 7
    sub eax, 3
    shl eax, 8
    mov FallVX[esi * 4], eax        ; sideways drift
    INVOKE RandBelow, 4
    neg eax
    shl eax, 8
    mov FallVY[esi * 4], eax        ; small upward pop before falling
    INVOKE RandBelow, 25
    sub eax, 12
    jnz DF_Spin
    mov eax, 9
DF_Spin:
    mov FallW[esi * 4], eax         ; spin speed (may be negative)
    mov FallRot[esi * 4], 0
    mov FallBnc[esi], 0
    mov al, Grid[esi]
    mov FallColor[esi], al
    mov Grid[esi], 0
    inc edi
DF_Next:
    inc esi
    cmp esi, gCells
    jb  DF_Chk
    cmp edi, 0
    je  DF_End
    mov eax, edi
    imul eax, POINTS_DROP
    add score, eax
    INVOKE PlaySfx, 160, 90, 1
DF_End:
    ret
DropFloating ENDP

; UpdateFalling - gravity, spin, wall bounce and floor bounce for dropped bubbles
UpdateFalling PROC USES ebx esi
    xor esi, esi
UF_Loop:
    cmp FallColor[esi], 0
    je  UF_Next
    add FallVY[esi * 4], G_FP
    mov eax, FallVX[esi * 4]
    add FallX[esi * 4], eax
    mov eax, FallVY[esi * 4]
    add FallY[esi * 4], eax
    mov eax, FallRot[esi * 4]       ; spin angle kept in 0..575
    add eax, FallW[esi * 4]
    jns UF_RotPos
    add eax, 576
UF_RotPos:
    cmp eax, 576
    jb  UF_RotOk
    sub eax, 576
UF_RotOk:
    mov FallRot[esi * 4], eax
    mov eax, FallX[esi * 4]         ; side walls
    cmp eax, gMinXFP
    jge UF_NoL
    mov eax, gMinXFP
    mov FallX[esi * 4], eax
    neg FallVX[esi * 4]
UF_NoL:
    mov eax, FallX[esi * 4]
    cmp eax, gMaxXFP
    jle UF_NoR
    mov eax, gMaxXFP
    mov FallX[esi * 4], eax
    neg FallVX[esi * 4]
UF_NoR:
    mov ebx, gR                     ; floor: bottom of bubble touches FLOOR_Y
    shl ebx, 8
    mov eax, FallY[esi * 4]
    add eax, ebx
    cmp eax, FLOOR_FP
    jl  UF_Next
    mov eax, FLOOR_FP
    sub eax, ebx
    mov FallY[esi * 4], eax         ; rest exactly on the floor
    mov eax, FallVY[esi * 4]
    imul eax, 3                     ; bounce keeps 60 % of the speed
    cdq
    mov ecx, 5
    idiv ecx
    neg eax
    mov FallVY[esi * 4], eax
    inc FallBnc[esi]
    INVOKE PlaySfx, 130, 30, 0
    cmp FallBnc[esi], 3
    jae UF_Pop
    cmp FallVY[esi * 4], -768       ; too weak to bounce again
    jg  UF_Pop
    jmp UF_Next
UF_Pop:                             ; after the last bounce the bubble bursts
    mov eax, FallX[esi * 4]
    sar eax, 8
    mov ebx, FallY[esi * 4]
    sar ebx, 8
    movzx ecx, FallColor[esi]
    INVOKE SpawnBurst, eax, ebx, ecx
    mov FallColor[esi], 0
UF_Next:
    inc esi
    cmp esi, gCells
    jb  UF_Loop
    ret
UpdateFalling ENDP

;============================================================
; MODULE: shot movement, collision, landing
;============================================================

; CheckHit - 1 in EAX if the shot touches the ceiling or any bubble
CheckHit PROC USES ebx esi edi, px:SDWORD, py:SDWORD
    mov eax, gR
    cmp py, eax
    jle CH_Yes
    xor esi, esi
CH_Row:
    xor edi, edi
CH_Col:
    mov eax, esi
    imul eax, gCols
    add eax, edi
    cmp Grid[eax], 0
    je  CH_Next
    INVOKE CellCenter, esi, edi     ; EAX = cx, EDX = cy
    sub eax, px
    imul eax, eax                   ; dx^2
    mov ebx, eax
    sub edx, py
    imul edx, edx                   ; dy^2
    add ebx, edx
    cmp ebx, gHit2
    jl  CH_Yes
CH_Next:
    inc edi
    cmp edi, gCols
    jb  CH_Col
    inc esi
    cmp esi, gRows
    jb  CH_Row
    xor eax, eax
    ret
CH_Yes:
    mov eax, 1
    ret
CheckHit ENDP

; SnapToGrid - index of the empty cell whose centre is nearest to (px, py)
SnapToGrid PROC USES ebx esi edi, px:SDWORD, py:SDWORD
    LOCAL best:DWORD, bestIdx:DWORD
    mov best, 7FFFFFFFh
    mov bestIdx, 0
    xor esi, esi
SG_Row:
    xor edi, edi
SG_Col:
    mov ebx, esi
    imul ebx, gCols
    add ebx, edi
    cmp Grid[ebx], 0
    jne SG_Next
    INVOKE CellCenter, esi, edi
    sub eax, px
    imul eax, eax
    sub edx, py
    imul edx, edx
    add eax, edx
    cmp eax, best
    jge SG_Next
    mov best, eax
    mov bestIdx, ebx
SG_Next:
    inc edi
    cmp edi, gCols
    jb  SG_Col
    inc esi
    cmp esi, gRows
    jb  SG_Row
    mov eax, bestIdx
    ret
SnapToGrid ENDP

; CheckEndOrContinue - decide lose / win / next turn
CheckEndOrContinue PROC USES ebx
    mov ebx, gRows                  ; any bubble in the last row = lose
    dec ebx
    imul ebx, gCols
CE_Lose:
    cmp Grid[ebx], 0
    jne CE_Lost
    inc ebx
    cmp ebx, gCells
    jb  CE_Lose
    xor ebx, ebx                    ; empty board = win
CE_Win:
    cmp Grid[ebx], 0
    jne CE_Continue
    inc ebx
    cmp ebx, gCells
    jb  CE_Win
    mov gameState, STATE_WON
    INVOKE PlayJingle, 0
    ret
CE_Lost:
    mov gameState, STATE_LOST
    INVOKE PlayJingle, 1
    ret
CE_Continue:
    mov eax, nextColor              ; next becomes current, roll a new next
    mov curColor, eax
    call PickColor
    mov nextColor, eax
    mov gameState, STATE_AIMING
    ret
CheckEndOrContinue ENDP

; LandShot - snap the bubble into the grid, resolve matches, falling, end checks
LandShot PROC USES ebx, px:SDWORD, py:SDWORD
    INVOKE SnapToGrid, px, py
    mov ebx, eax
    mov eax, curColor
    mov Grid[ebx], al
    INVOKE PlaySfx, 260, 30, 0
    INVOKE FindMatches, ebx
    call DropFloating
    call CheckEndOrContinue
    ret
LandShot ENDP

; UpdateShot - move the flying bubble one tick, in SUBSTEPS small steps
UpdateShot PROC USES ebx
    LOCAL px:SDWORD, py:SDWORD
    mov ebx, SUBSTEPS
US_Step:
    mov eax, shotVX
    add shotX, eax
    mov eax, shotVY
    add shotY, eax
    mov eax, shotX                  ; left wall bounce
    cmp eax, gMinXFP
    jge US_NoLeft
    mov eax, gMinXFP
    mov shotX, eax
    neg shotVX
    INVOKE PlaySfx, 340, 20, 0
US_NoLeft:
    mov eax, shotX                  ; right wall bounce
    cmp eax, gMaxXFP
    jle US_NoRight
    mov eax, gMaxXFP
    mov shotX, eax
    neg shotVX
    INVOKE PlaySfx, 340, 20, 0
US_NoRight:
    mov eax, shotX
    sar eax, 8                      ; fixed point -> pixels
    mov px, eax
    mov eax, shotY
    sar eax, 8
    mov py, eax
    INVOKE CheckHit, px, py
    cmp eax, 0
    jne US_Hit
    dec ebx
    jnz US_Step
    ret
US_Hit:
    INVOKE LandShot, px, py
    ret
UpdateShot ENDP

; UpdateGame - one logic tick (never draws)
UpdateGame PROC
    inc tickCount
    call UpdateFalling
    call UpdateParticles
    cmp gameState, STATE_AIMING
    je  UG_Aim
    cmp gameState, STATE_FLYING
    je  UG_Fly
    ret
UG_Aim:
    call HandleKeys
    ret
UG_Fly:
    call UpdateShot
    ret
UpdateGame ENDP

;============================================================
; MODULE: rendering (never changes game data)
;============================================================

; DiscOff - ellipse with corners (ctrX+offA, ctrY+offB) .. (ctrX+offC, ctrY+offD)
DiscOff PROC, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, offA:SDWORD, offB:SDWORD, offC:SDWORD, offD:SDWORD
    LOCAL e1:SDWORD, e2:SDWORD, e3:SDWORD, e4:SDWORD
    mov eax, ctrX
    add eax, offA
    mov e1, eax
    mov eax, ctrY
    add eax, offB
    mov e2, eax
    mov eax, ctrX
    add eax, offC
    mov e3, eax
    mov eax, ctrY
    add eax, offD
    mov e4, eax
    INVOKE Ellipse, hdc, e1, e2, e3, e4
    ret
DiscOff ENDP

; DrawSphere - a glossy ball built from four layers:
;   dark rim disc, base-colour body (shifted up-left), light blob, white specular dot
DrawSphere PROC USES ebx esi, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, rad:SDWORD, colorIn:DWORD
    LOCAL q:SDWORD, a1:SDWORD, a2:SDWORD, a3:SDWORD, a4:SDWORD
    mov esi, colorIn
    mov eax, rad
    xor edx, edx
    mov ecx, 6
    div ecx
    inc eax
    mov q, eax                      ; rim thickness = rad/6 + 1
    ; 1. dark disc (the shadowed rim)
    INVOKE SelectObject, hdc, BrushDark[esi * 4]
    mov eax, rad
    neg eax
    mov ebx, rad
    INVOKE DiscOff, hdc, ctrX, ctrY, eax, eax, ebx, ebx
    ; 2. body, shifted up-left so a dark crescent remains bottom-right
    INVOKE SelectObject, hdc, BrushBase[esi * 4]
    mov eax, rad
    sub eax, q
    mov ebx, rad
    neg ebx
    INVOKE DiscOff, hdc, ctrX, ctrY, ebx, ebx, eax, eax
    ; 3. light blob toward the light source (upper left)
    INVOKE SelectObject, hdc, BrushLight[esi * 4]
    INVOKE Frac, rad, -70
    mov a1, eax
    INVOKE Frac, rad, 10
    mov a2, eax
    INVOKE DiscOff, hdc, ctrX, ctrY, a1, a1, a2, a2
    ; 4. white specular highlight
    INVOKE SelectObject, hdc, whiteBrush
    INVOKE Frac, rad, -58
    mov a1, eax
    INVOKE Frac, rad, -64
    mov a2, eax
    INVOKE Frac, rad, -28
    mov a3, eax
    INVOKE Frac, rad, -34
    mov a4, eax
    INVOKE DiscOff, hdc, ctrX, ctrY, a1, a2, a3, a4
    ret
DrawSphere ENDP

; DrawBubble - sphere at the current level's bubble size
DrawBubble PROC, hdc:DWORD, pxc:SDWORD, pyc:SDWORD, colorIn:DWORD
    INVOKE DrawSphere, hdc, pxc, pyc, gR, colorIn
    ret
DrawBubble ENDP

; DrawSpinMark - a dark dot orbiting the ball centre so its spin is visible
DrawSpinMark PROC USES ebx esi, hdc:DWORD, ctrX:SDWORD, ctrY:SDWORD, colorIn:DWORD, rotIn:DWORD
    LOCAL markX:SDWORD, markY:SDWORD, markR:SDWORD
    mov eax, rotIn
    sar eax, 4
    mov esi, eax                    ; angle index 0..35
    INVOKE Frac, gR, 58
    mov ebx, eax                    ; orbit radius
    mov eax, Cos36[esi * 4]
    imul eax, ebx
    sar eax, 8
    add eax, ctrX
    mov markX, eax
    mov eax, Sin36[esi * 4]
    imul eax, ebx
    sar eax, 8
    add eax, ctrY
    mov markY, eax
    INVOKE Frac, gR, 20
    inc eax
    mov markR, eax
    mov ebx, colorIn
    INVOKE SelectObject, hdc, BrushDark[ebx * 4]
    mov ebx, markR
    mov eax, ebx
    neg eax
    INVOKE DiscOff, hdc, markX, markY, eax, eax, ebx, ebx
    ret
DrawSpinMark ENDP

; DrawLine - line with its own temporary pen
DrawLine PROC USES ebx, hdc:DWORD, x1:SDWORD, y1:SDWORD, x2:SDWORD, y2:SDWORD, colorIn:DWORD, wid:DWORD
    LOCAL hOld:DWORD
    INVOKE CreatePen, PS_SOLID, wid, colorIn
    mov ebx, eax
    INVOKE SelectObject, hdc, ebx
    mov hOld, eax
    INVOKE MoveToEx, hdc, x1, y1, NULL
    INVOKE LineTo, hdc, x2, y2
    INVOKE SelectObject, hdc, hOld
    INVOKE DeleteObject, ebx
    ret
DrawLine ENDP

; PutText - draw a zero-terminated string in a box starting at (tx, ty), width tw
PutText PROC, hdc:DWORD, lpText:DWORD, tx:SDWORD, ty:SDWORD, tw:SDWORD, fmtBits:DWORD
    LOCAL rc:RECT
    mov eax, tx
    mov rc.left, eax
    add eax, tw
    mov rc.right, eax
    mov eax, ty
    mov rc.top, eax
    add eax, 200
    mov rc.bottom, eax
    mov ecx, fmtBits
    or  ecx, DT_SINGLELINE OR DT_NOCLIP
    INVOKE DrawTextA, hdc, lpText, -1, ADDR rc, ecx
    ret
PutText ENDP

; DrawMenu - title and the selectable difficulty list
DrawMenu PROC USES ebx esi edi, hdc:DWORD
    LOCAL rc:RECT
    LOCAL buf[96]:BYTE
    LOCAL kk:DWORD
    INVOKE SelectObject, hdc, hFontTitle
    INVOKE SetTextColor, hdc, 00FFFFFFh
    INVOKE PutText, hdc, OFFSET txtTitle, 0, SCREEN_H * 6 / 100, SCREEN_W, DT_CENTER
    INVOKE SelectObject, hdc, hFontMid
    INVOKE SetTextColor, hdc, 00D0C0A0h
    INVOKE PutText, hdc, OFFSET txtSub, 0, SCREEN_H * 18 / 100, SCREEN_W, DT_CENTER

    xor esi, esi                    ; item index
DM_Loop:
    mov eax, esi
    imul eax, MENU_ITEM_H
    add eax, MENU_Y0
    mov ebx, eax                    ; EBX = top of this item
    mov rc.left, MENU_X0
    mov rc.top, ebx
    mov rc.right, SCREEN_W - MENU_X0
    add eax, MENU_ITEM_H - 12
    mov rc.bottom, eax
    mov edi, dimBrush
    cmp esi, menuSel
    jne DM_Fill
    mov edi, hiBrush                ; selected item is highlighted
DM_Fill:
    INVOKE FillRect, hdc, ADDR rc, edi

    INVOKE SelectObject, hdc, hFontMenu
    INVOKE SetTextColor, hdc, 00FFFFFFh
    lea edi, [ebx + 8]
    INVOKE PutText, hdc, LvlNameTbl[esi * 4], MENU_X0 + 28, edi, 300, DT_LEFT

    mov eax, LvlCols[esi * 4]       ; starting balls = columns * rows
    imul eax, LvlRows[esi * 4]
    mov edi, eax
    INVOKE wsprintfA, ADDR buf, OFFSET fmtInfo, edi, LvlColors[esi * 4]
    INVOKE SelectObject, hdc, hFontMid
    INVOKE SetTextColor, hdc, 00E0D0B0h
    lea edi, [ebx + 46]
    INVOKE PutText, hdc, ADDR buf, MENU_X0 + 28, edi, 360, DT_LEFT

    mov kk, 0                       ; one small ball per colour in this level
DM_Sph:
    mov eax, kk
    imul eax, 34
    mov ecx, SCREEN_W - MENU_X0 - 30
    sub ecx, eax
    lea edx, [ebx + (MENU_ITEM_H - 12) / 2]
    mov eax, kk
    inc eax
    INVOKE DrawSphere, hdc, ecx, edx, 14, eax
    inc kk
    mov eax, kk
    cmp eax, LvlColors[esi * 4]
    jb  DM_Sph

    inc esi
    cmp esi, NUM_LEVELS
    jb  DM_Loop

    INVOKE SelectObject, hdc, hFontSmall
    INVOKE SetTextColor, hdc, 00B0A090h
    INVOKE PutText, hdc, OFFSET txtMenuHint, 0, MENU_Y0 + NUM_LEVELS * MENU_ITEM_H + 12, SCREEN_W, DT_CENTER
    ret
DrawMenu ENDP

; DrawPlay - board, falling bubbles, particles, shooter, HUD, win/lose banner
DrawPlay PROC USES ebx esi edi, hdc:DWORD
    LOCAL rc:RECT
    LOCAL aimX:SDWORD, aimY:SDWORD
    LOCAL buf[64]:BYTE

    ; --- danger line (top of the losing row) ---
    mov ebx, gRows
    dec ebx
    imul ebx, gRowH
    INVOKE DrawLine, hdc, 0, ebx, SCREEN_W, ebx, 003030C0h, 2

    ; --- grid bubbles ---
    xor esi, esi                    ; row
DP_Row:
    xor edi, edi                    ; col
DP_Col:
    mov eax, esi
    imul eax, gCols
    add eax, edi
    movzx ebx, Grid[eax]
    cmp ebx, 0
    je  DP_NextCell
    INVOKE CellCenter, esi, edi
    INVOKE DrawBubble, hdc, eax, edx, ebx
DP_NextCell:
    inc edi
    cmp edi, gCols
    jb  DP_Col
    inc esi
    cmp esi, gRows
    jb  DP_Row

    ; --- falling bubbles (with spin marker) ---
    xor esi, esi
DP_Fall:
    movzx ebx, FallColor[esi]
    cmp ebx, 0
    je  DP_FallNext
    mov eax, FallX[esi * 4]
    sar eax, 8
    mov edx, FallY[esi * 4]
    sar edx, 8
    INVOKE DrawBubble, hdc, eax, edx, ebx
    mov eax, FallX[esi * 4]
    sar eax, 8
    mov edx, FallY[esi * 4]
    sar edx, 8
    INVOKE DrawSpinMark, hdc, eax, edx, ebx, FallRot[esi * 4]
DP_FallNext:
    inc esi
    cmp esi, gCells
    jb  DP_Fall

    ; --- pop particles ---
    xor esi, esi
DP_Part:
    cmp PartLife[esi * 4], 0
    je  DP_PartNext
    mov eax, gR                     ; radius shrinks as the particle ages
    imul eax, PartLife[esi * 4]
    cdq
    mov ecx, PART_LIFE * 3
    idiv ecx
    add eax, 2
    mov ebx, eax
    mov edi, PartColor[esi * 4]
    INVOKE SelectObject, hdc, BrushLight[edi * 4]
    mov eax, PartX[esi * 4]
    sar eax, 8
    mov ecx, PartY[esi * 4]
    sar ecx, 8
    mov edx, ebx
    neg edx
    INVOKE DiscOff, hdc, eax, ecx, edx, edx, ebx, ebx
DP_PartNext:
    inc esi
    cmp esi, MAX_PART
    jb  DP_Part

    ; --- shooter / aim guide / flying bubble ---
    cmp gameState, STATE_AIMING
    jne DP_NotAim
    INVOKE SelectObject, hdc, whiteBrush
    mov ebx, 1                      ; aim dots k = 1..AIM_DOTS
DP_Dot:
    mov esi, aimIdx
    mov eax, CosTable[esi * 4]
    imul eax, ebx
    imul eax, DOT_STEP
    cdq
    mov ecx, SPEED_FP
    idiv ecx
    add eax, SHOOT_X
    mov aimX, eax
    mov eax, SinTable[esi * 4]
    imul eax, ebx
    imul eax, DOT_STEP
    cdq
    mov ecx, SPEED_FP
    idiv ecx
    mov edx, SHOOT_Y
    sub edx, eax
    mov aimY, edx
    INVOKE DiscOff, hdc, aimX, aimY, -3, -3, 3, 3
    inc ebx
    cmp ebx, AIM_DOTS
    jbe DP_Dot
    INVOKE DrawBubble, hdc, SHOOT_X, SHOOT_Y, curColor
    jmp DP_Hud
DP_NotAim:
    cmp gameState, STATE_FLYING
    jne DP_Hud
    mov eax, shotX
    sar eax, 8
    mov ebx, shotY
    sar ebx, 8
    INVOKE DrawBubble, hdc, eax, ebx, curColor

DP_Hud:
    ; --- score and level ---
    INVOKE SelectObject, hdc, hFontMid
    INVOKE SetTextColor, hdc, 00FFFFFFh
    INVOKE wsprintfA, ADDR buf, OFFSET fmtScore, score
    INVOKE PutText, hdc, ADDR buf, 24, SCREEN_H - PANEL_H + 14, 360, DT_LEFT
    mov eax, gLevel
    mov ebx, LvlNameTbl[eax * 4]
    INVOKE wsprintfA, ADDR buf, OFFSET fmtLevel, ebx, gColors
    INVOKE PutText, hdc, ADDR buf, 24, SCREEN_H - PANEL_H + 46, 360, DT_LEFT

    ; --- next bubble ---
    mov ebx, PREV_X
    sub ebx, gR
    sub ebx, 76
    INVOKE PutText, hdc, OFFSET txtNext, ebx, PREV_Y - 12, 70, DT_LEFT
    INVOKE DrawBubble, hdc, PREV_X, PREV_Y, nextColor

    ; --- help text ---
    INVOKE SelectObject, hdc, hFontSmall
    INVOKE SetTextColor, hdc, 00B0A090h
    INVOKE PutText, hdc, OFFSET txtHelp1, 0, SCREEN_H - 44, SCREEN_W, DT_CENTER
    INVOKE PutText, hdc, OFFSET txtHelp2, 0, SCREEN_H - 24, SCREEN_W, DT_CENTER

    ; --- win / lose banner ---
    cmp gameState, STATE_WON
    jb  DP_Done
    mov rc.left, 0
    mov rc.top, SCREEN_H / 2 - 100
    mov rc.right, SCREEN_W
    mov rc.bottom, SCREEN_H / 2 + 60
    INVOKE FillRect, hdc, ADDR rc, blackBrush
    mov ebx, OFFSET txtWin
    mov edi, 0040D0FFh
    cmp gameState, STATE_WON
    je  DP_Banner
    mov ebx, OFFSET txtLose
    mov edi, 004040FFh
DP_Banner:
    INVOKE SelectObject, hdc, hFontTitle
    INVOKE SetTextColor, hdc, edi
    INVOKE PutText, hdc, ebx, 0, SCREEN_H / 2 - 95, SCREEN_W, DT_CENTER
    INVOKE SelectObject, hdc, hFontMid
    INVOKE SetTextColor, hdc, 00D0D0D0h
    INVOKE PutText, hdc, OFFSET txtRetry, 0, SCREEN_H / 2 + 15, SCREEN_W, DT_CENTER
DP_Done:
    ret
DrawPlay ENDP

; RenderGame - draws one complete frame onto the game-size back buffer
RenderGame PROC, hdc:DWORD
    INVOKE BitBlt, hdc, 0, 0, SCREEN_W, SCREEN_H, hBgDC, 0, 0, SRCCOPY
    INVOKE SelectObject, hdc, nullPen
    INVOKE SetBkMode, hdc, TRANSPARENT
    cmp gameState, STATE_MENU
    jne RG_Play
    INVOKE DrawMenu, hdc
    ret
RG_Play:
    INVOKE DrawPlay, hdc
    ret
RenderGame ENDP

;============================================================
; MODULE: window procedure
;============================================================
WndProc PROC USES ebx esi edi, hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
    LOCAL ps:PAINTSTRUCT
    LOCAL hdcWnd:DWORD
    LOCAL rcB:RECT

    mov eax, uMsg
    cmp eax, WM_TIMER
    je  OnTimer
    cmp eax, WM_PAINT
    je  OnPaint
    cmp eax, WM_ERASEBKGND
    je  OnErase
    cmp eax, WM_SIZE
    je  OnSize
    cmp eax, WM_KEYDOWN
    je  OnKey
    cmp eax, WM_MOUSEMOVE
    je  OnMouseMove
    cmp eax, WM_LBUTTONDOWN
    je  OnLDown
    cmp eax, WM_RBUTTONDOWN
    je  OnRDown
    cmp eax, WM_DESTROY
    je  OnDestroy
    jmp OnDefault

OnTimer:
    call UpdateGame
    INVOKE InvalidateRect, hWnd, NULL, FALSE
    xor eax, eax
    ret

OnErase:                            ; everything is repainted: skip Windows' erase
    mov eax, 1
    ret

OnSize:                             ; remember client size, recompute letterbox
    mov eax, lParam
    movzx ecx, ax
    mov gClientW, ecx
    shr eax, 16
    mov gClientH, eax
    call ComputeView
    xor eax, eax
    ret

OnPaint:                            ; draw at game size, then scale to the window
    INVOKE BeginPaint, hWnd, ADDR ps
    mov hdcWnd, eax
    INVOKE RenderGame, hMemDC
    mov rcB.left, 0                 ; black bars: left
    mov rcB.top, 0
    mov eax, viewX
    mov rcB.right, eax
    mov eax, gClientH
    mov rcB.bottom, eax
    INVOKE FillRect, hdcWnd, ADDR rcB, blackBrush
    mov eax, viewX                  ; right
    add eax, viewW
    mov rcB.left, eax
    mov eax, gClientW
    mov rcB.right, eax
    INVOKE FillRect, hdcWnd, ADDR rcB, blackBrush
    mov rcB.left, 0                 ; top
    mov eax, gClientW
    mov rcB.right, eax
    mov rcB.top, 0
    mov eax, viewY
    mov rcB.bottom, eax
    INVOKE FillRect, hdcWnd, ADDR rcB, blackBrush
    mov eax, viewY                  ; bottom
    add eax, viewH
    mov rcB.top, eax
    mov eax, gClientH
    mov rcB.bottom, eax
    INVOKE FillRect, hdcWnd, ADDR rcB, blackBrush
    INVOKE SetStretchBltMode, hdcWnd, STRETCH_MODE
    INVOKE StretchBlt, hdcWnd, viewX, viewY, viewW, viewH, hMemDC, 0, 0, SCREEN_W, SCREEN_H, SRCCOPY
    INVOKE EndPaint, hWnd, ADDR ps
    xor eax, eax
    ret

OnKey:
    test lParam, 40000000h          ; ignore auto-repeat
    jnz K_Done
    mov eax, wParam
    cmp eax, VK_F1                  ; F1..F4 = window size presets
    jb  K_NotF
    cmp eax, VK_F4
    ja  K_NotF
    sub eax, VK_F1
    mov eax, PresetPct[eax * 4]
    INVOKE SetWindowScale, hWnd, eax
    jmp K_Done
K_NotF:
    cmp eax, VK_F5                  ; F5 = maximise
    jne K_NotF5
    INVOKE ShowWindow, hWnd, SW_MAXIMIZE
    jmp K_Done
K_NotF5:
    cmp eax, 'M'                    ; M = sound on/off
    jne K_NotM
    xor sndOn, 1
    jmp K_Done
K_NotM:
    cmp eax, VK_ESCAPE
    je  K_Esc
    cmp gameState, STATE_MENU
    je  K_MenuKeys
    ; ---- keys while playing ----
    cmp eax, VK_SPACE
    je  K_Space
    cmp eax, 'C'
    je  K_Swap
    cmp eax, VK_UP
    je  K_Swap
    cmp eax, 'R'
    je  K_Restart
    cmp eax, VK_RETURN
    je  K_Enter
    cmp eax, VK_PRIOR
    je  K_Harder
    cmp eax, VK_NEXT
    je  K_Easier
    cmp eax, '1'
    jb  K_Done
    cmp eax, '0' + NUM_LEVELS
    ja  K_Done
    sub eax, '1'
    INVOKE StartLevel, eax
    jmp K_Done
K_Space:
    cmp gameState, STATE_WON
    jae K_Restart
    call Shoot
    jmp K_Done
K_Enter:
    cmp gameState, STATE_WON
    jae K_Restart
    jmp K_Done
K_Swap:
    call SwapBubbles
    jmp K_Done
K_Restart:
    INVOKE StartLevel, gLevel
    jmp K_Done
K_Harder:
    mov eax, gLevel
    inc eax
    cmp eax, NUM_LEVELS
    jb  K_Go
    mov eax, NUM_LEVELS - 1
K_Go:
    INVOKE StartLevel, eax
    jmp K_Done
K_Easier:
    mov eax, gLevel
    cmp eax, 0
    je  K_Go
    dec eax
    jmp K_Go
K_Esc:
    cmp gameState, STATE_MENU
    je  K_Quit
    mov gameState, STATE_MENU       ; Esc while playing returns to the menu
    jmp K_Done
K_Quit:
    INVOKE DestroyWindow, hWnd
    jmp K_Done
K_MenuKeys:
    cmp eax, VK_UP
    je  KM_Up
    cmp eax, VK_DOWN
    je  KM_Down
    cmp eax, VK_RETURN
    je  KM_Go
    cmp eax, VK_SPACE
    je  KM_Go
    jmp K_Done
KM_Up:
    cmp menuSel, 0
    jne KM_Up2
    mov menuSel, NUM_LEVELS - 1
    jmp K_Done
KM_Up2:
    dec menuSel
    jmp K_Done
KM_Down:
    inc menuSel
    cmp menuSel, NUM_LEVELS
    jb  K_Done
    mov menuSel, 0
    jmp K_Done
KM_Go:
    INVOKE StartLevel, menuSel
K_Done:
    xor eax, eax
    ret

OnMouseMove:
    mov eax, lParam
    movsx ecx, ax                   ; low word  = x
    shr eax, 16
    movsx edx, ax                   ; high word = y
    INVOKE ToLogical, ecx, edx
    cmp gameState, STATE_MENU
    je  MM_Menu
    INVOKE AimAtMouse, lgX, lgY
    jmp MM_Done
MM_Menu:
    call MenuHover
MM_Done:
    xor eax, eax
    ret

OnLDown:
    mov eax, lParam
    movsx ecx, ax
    shr eax, 16
    movsx edx, ax
    INVOKE ToLogical, ecx, edx
    cmp gameState, STATE_MENU
    je  L_Menu
    cmp gameState, STATE_WON
    jae L_Restart                   ; won or lost: click restarts
    mov eax, lgX                    ; click on the NEXT bubble = swap
    sub eax, PREV_X
    imul eax, eax
    mov edx, lgY
    sub edx, PREV_Y
    imul edx, edx
    add eax, edx
    mov ecx, gR
    imul ecx, ecx
    cmp eax, ecx
    jle L_Swap
    INVOKE AimAtMouse, lgX, lgY
    call Shoot
    jmp L_Done
L_Menu:
    call MenuHover
    cmp eax, 0
    je  L_Done
    INVOKE StartLevel, menuSel
    jmp L_Done
L_Swap:
    call SwapBubbles
    jmp L_Done
L_Restart:
    INVOKE StartLevel, gLevel
L_Done:
    xor eax, eax
    ret

OnRDown:
    call SwapBubbles
    xor eax, eax
    ret

OnDestroy:
    INVOKE KillTimer, hWnd, 1
    INVOKE PostQuitMessage, 0
    xor eax, eax
    ret

OnDefault:
    INVOKE DefWindowProcA, hWnd, uMsg, wParam, lParam
    ret
WndProc ENDP

;============================================================
; MODULE: main
;============================================================
main PROC
    LOCAL wc:WNDCLASSEX
    LOCAL msg:MSG

    call Randomize                  ; Irvine32: seed the random generator
    call InitGraphics
    INVOKE StartLevel, 0            ; sets up geometry (menu is shown on top)
    mov gameState, STATE_MENU

    INVOKE GetModuleHandleA, NULL
    mov hInstance, eax

    mov wc.cbSize, SIZEOF WNDCLASSEX
    mov wc.style, CS_HREDRAW OR CS_VREDRAW
    mov wc.lpfnWndProc, OFFSET WndProc
    mov wc.cbClsExtra, 0
    mov wc.cbWndExtra, 0
    mov eax, hInstance
    mov wc.hInstance, eax
    mov wc.hIcon, NULL
    mov wc.hIconSm, NULL
    mov wc.hbrBackground, NULL
    mov wc.lpszMenuName, NULL
    mov wc.lpszClassName, OFFSET className
    INVOKE LoadCursorA, NULL, IDC_CROSS
    mov wc.hCursor, eax
    INVOKE RegisterClassExA, ADDR wc

    INVOKE CalcOuterSize, START_SCALE   ; EAX = width, EDX = height
    mov esi, eax
    mov ebx, edx
    INVOKE CreateWindowExA, 0, OFFSET className, OFFSET winTitle, WINDOW_STYLE,
           CW_USEDEFAULT, CW_USEDEFAULT, esi, ebx, NULL, NULL, hInstance, NULL
    mov hMainWnd, eax

    INVOKE ShowWindow, hMainWnd, SW_SHOW
    INVOKE UpdateWindow, hMainWnd
    INVOKE SetTimer, hMainWnd, 1, TIMER_MS, NULL

MsgLoop:
    INVOKE GetMessageA, ADDR msg, NULL, 0, 0
    cmp eax, 0
    jle ExitLoop
    INVOKE TranslateMessage, ADDR msg
    INVOKE DispatchMessageA, ADDR msg
    jmp MsgLoop

ExitLoop:
    INVOKE ExitProcess, 0
main ENDP
END main
