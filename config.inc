; ============================================================
; config.inc - everything you are likely to want to tweak
; ============================================================

; ---- SCREEN SIZE ------------------------------------------------
; The play-field is SCREEN_W x SCREEN_H "game pixels". The window can be
; resized freely and the picture scales to fit (black bars keep the shape).
; Bubble size is NOT fixed: each level fits its number of columns across
; SCREEN_W, so more columns = smaller bubbles, fewer columns = bigger ones.
; Make these bigger for a bigger/sharper game, smaller for a smaller one.
SCREEN_W     EQU 800
SCREEN_H     EQU 900

START_SCALE  EQU 100        ; first window size, % of SCREEN_W x SCREEN_H
                            ; (automatically capped to fit your monitor)
STRETCH_MODE EQU 3          ; 3 = fast scaling, 4 = smoother but slower

; ---- DIFFICULTY LEVELS ------------------------------------------
; For each level:  COLS   = bubbles per row  (max 32)  -> more = smaller bubbles
;                  COLORS = colours in play  (max 8)
;                  ROWS   = rows filled when the game starts
; Keep the NUM_LEVELS = 5 entries; just edit the numbers.
NUM_LEVELS   EQU 5

LV1_COLS     EQU 8          ; EASY
LV1_COLORS   EQU 3
LV1_ROWS     EQU 4

LV2_COLS     EQU 12         ; MEDIUM
LV2_COLORS   EQU 4
LV2_ROWS     EQU 7

LV3_COLS     EQU 16         ; HARD
LV3_COLORS   EQU 5
LV3_ROWS     EQU 9

LV4_COLS     EQU 22         ; EXPERT
LV4_COLORS   EQU 6
LV4_ROWS     EQU 11

LV5_COLS     EQU 28         ; INSANE
LV5_COLORS   EQU 8
LV5_ROWS     EQU 13

CLUSTER_PCT  EQU 40         ; % chance a starting bubble copies its left neighbour

; ---- hard limits (array sizes) ----------------------------------
MAX_COLS     EQU 32
MAX_ROWS     EQU 40
MAX_CELLS    EQU MAX_COLS * MAX_ROWS
MAX_COLORS   EQU 8
MAX_PART     EQU 900        ; particle pool for pop bursts

; ---- layout (derived from the screen size) ----------------------
PANEL_H      EQU SCREEN_H / 6                   ; bottom panel
SHOOT_X      EQU SCREEN_W / 2
SHOOT_Y      EQU SCREEN_H - (PANEL_H * 7) / 10
PREV_X       EQU (SCREEN_W * 78) / 100          ; "next bubble" preview
PREV_Y       EQU SHOOT_Y
FLOOR_Y      EQU SCREEN_H - PANEL_H             ; falling bubbles bounce here
FLOOR_FP     EQU FLOOR_Y * 256

MENU_X0      EQU SCREEN_W / 8
MENU_Y0      EQU SCREEN_H * 28 / 100
MENU_ITEM_H  EQU SCREEN_H * 10 / 100

; ---- aiming / physics -------------------------------------------
NUM_ANGLES   EQU 31          ; 15..165 degrees in 5 degree steps
MAX_AIM      EQU 30
AIM_START    EQU 15          ; index 15 = straight up
SPEED_FP     EQU 2560        ; table values = cos/sin * 10 px * 256
SPEED_PX     EQU 15          ; shot speed in game pixels per tick
SUBSTEPS     EQU 3           ; collision is checked this many times per tick
AIM_DOTS     EQU 12          ; dots in the aim guide
DOT_STEP     EQU SCREEN_H / 30

G_FP         EQU 190         ; gravity for falling bubbles (8.8 fixed point)
PART_PER_POP EQU 7           ; particles per popped bubble
PART_LIFE    EQU 26          ; particle lifetime in ticks
PART_GRAV    EQU 60

; ---- scoring ----------------------------------------------------
POINTS_MATCH EQU 10          ; per bubble in a matched group
POINTS_DROP  EQU 20          ; per bubble that falls

; ---- game states ------------------------------------------------
STATE_MENU   EQU 0
STATE_AIMING EQU 1
STATE_FLYING EQU 2
STATE_WON    EQU 3
STATE_LOST   EQU 4

TIMER_MS     EQU 16          ; ~60 ticks per second
