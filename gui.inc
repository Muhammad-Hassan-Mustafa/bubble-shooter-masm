; gui.inc - Windows API / GDI / Irvine32 declarations used by the game.
; Irvine32.inc is NOT included, so nothing here can clash with it.

INCLUDELIB kernel32.lib
INCLUDELIB user32.lib
INCLUDELIB gdi32.lib
INCLUDELIB Irvine32.lib

NULL            EQU 0
TRUE            EQU 1
FALSE           EQU 0

; ---- window messages ----
WM_DESTROY      EQU 0002h
WM_SIZE         EQU 0005h
WM_PAINT        EQU 000Fh
WM_ERASEBKGND   EQU 0014h
WM_KEYDOWN      EQU 0100h
WM_TIMER        EQU 0113h
WM_MOUSEMOVE    EQU 0200h
WM_LBUTTONDOWN  EQU 0201h
WM_RBUTTONDOWN  EQU 0204h

; ---- styles / misc ----
CS_HREDRAW      EQU 0002h
CS_VREDRAW      EQU 0001h
WS_OVERLAPPEDWINDOW EQU 00CF0000h       ; resizable window with maximize box
WINDOW_STYLE    EQU WS_OVERLAPPEDWINDOW
CW_USEDEFAULT   EQU 80000000h
SW_SHOW         EQU 5
SW_MAXIMIZE     EQU 3
SW_RESTORE      EQU 9
SWP_NOMOVE      EQU 0002h
SWP_NOZORDER    EQU 0004h
IDC_CROSS       EQU 32515
TRANSPARENT     EQU 1
SRCCOPY         EQU 00CC0020h
PS_SOLID        EQU 0
WHITE_BRUSH     EQU 0
BLACK_BRUSH     EQU 4
NULL_PEN        EQU 8
DT_LEFT         EQU 0
DT_CENTER       EQU 1
DT_SINGLELINE   EQU 20h
DT_NOCLIP       EQU 0100h

VK_ESCAPE       EQU 1Bh
VK_RETURN       EQU 0Dh
VK_SPACE        EQU 20h
VK_PRIOR        EQU 21h                 ; Page Up
VK_NEXT         EQU 22h                 ; Page Down
VK_LEFT         EQU 25h
VK_UP           EQU 26h
VK_RIGHT        EQU 27h
VK_DOWN         EQU 28h
VK_F1           EQU 70h
VK_F4           EQU 73h
VK_F5           EQU 74h

; ---- structures ----
POINT STRUCT
    x       SDWORD ?
    y       SDWORD ?
POINT ENDS

RECT STRUCT
    left    SDWORD ?
    top     SDWORD ?
    right   SDWORD ?
    bottom  SDWORD ?
RECT ENDS

MSG STRUCT
    hwnd    DWORD ?
    message DWORD ?
    wParam  DWORD ?
    lParam  DWORD ?
    time    DWORD ?
    pt      POINT <>
MSG ENDS

WNDCLASSEX STRUCT
    cbSize          DWORD ?
    style           DWORD ?
    lpfnWndProc     DWORD ?
    cbClsExtra      DWORD ?
    cbWndExtra      DWORD ?
    hInstance       DWORD ?
    hIcon           DWORD ?
    hCursor         DWORD ?
    hbrBackground   DWORD ?
    lpszMenuName    DWORD ?
    lpszClassName   DWORD ?
    hIconSm         DWORD ?
WNDCLASSEX ENDS

PAINTSTRUCT STRUCT
    hdc         DWORD ?
    fErase      DWORD ?
    rcPaint     RECT <>
    fRestore    DWORD ?
    fIncUpdate  DWORD ?
    rgbReserved BYTE 32 DUP(?)
PAINTSTRUCT ENDS

; ---- kernel32 / Irvine32 ----
ExitProcess         PROTO, dwExitCode:DWORD
GetModuleHandleA    PROTO, lpModuleName:DWORD
CreateThread        PROTO, lpAttr:DWORD, dwStack:DWORD, lpStart:DWORD, lpParm:DWORD, dwCreate:DWORD, lpId:DWORD
CloseHandle         PROTO, hObj:DWORD
Beep                PROTO, dwFreq:DWORD, dwDur:DWORD
Randomize           PROTO                       ; Irvine32: seeds the generator
RandomRange         PROTO                       ; Irvine32: EAX = n in, EAX = 0..n-1 out

; ---- user32 ----
LoadCursorA         PROTO, hInst:DWORD, lpCursorName:DWORD
RegisterClassExA    PROTO, lpwcx:DWORD
AdjustWindowRect    PROTO, lpRect:DWORD, dwStyle:DWORD, bMenu:DWORD
CreateWindowExA     PROTO, exStyle:DWORD, lpClass:DWORD, lpTitle:DWORD, dwStyle:DWORD,
                           xP:SDWORD, yP:SDWORD, nW:SDWORD, nH:SDWORD,
                           hParent:DWORD, hMenu:DWORD, hInst:DWORD, lpParam:DWORD
ShowWindow          PROTO, hWnd:DWORD, nCmdShow:DWORD
UpdateWindow        PROTO, hWnd:DWORD
DestroyWindow       PROTO, hWnd:DWORD
SetWindowPos        PROTO, hWnd:DWORD, hAfter:DWORD, xP:SDWORD, yP:SDWORD, cxP:SDWORD, cyP:SDWORD, uFlg:DWORD
GetSystemMetrics    PROTO, nIndex:DWORD
SetTimer            PROTO, hWnd:DWORD, nIDEvent:DWORD, uElapse:DWORD, lpTimerFunc:DWORD
KillTimer           PROTO, hWnd:DWORD, uIDEvent:DWORD
GetMessageA         PROTO, lpMsg:DWORD, hWnd:DWORD, wMin:DWORD, wMax:DWORD
TranslateMessage    PROTO, lpMsg:DWORD
DispatchMessageA    PROTO, lpMsg:DWORD
PostQuitMessage     PROTO, nExitCode:DWORD
DefWindowProcA      PROTO, hWnd:DWORD, uMsg:DWORD, wParam:DWORD, lParam:DWORD
InvalidateRect      PROTO, hWnd:DWORD, lpRect:DWORD, bErase:DWORD
BeginPaint          PROTO, hWnd:DWORD, lpPaint:DWORD
EndPaint            PROTO, hWnd:DWORD, lpPaint:DWORD
GetDC               PROTO, hWnd:DWORD
ReleaseDC           PROTO, hWnd:DWORD, hDC:DWORD
FillRect            PROTO, hDC:DWORD, lprc:DWORD, hbr:DWORD
DrawTextA           PROTO, hDC:DWORD, lpchText:DWORD, cchText:SDWORD, lprc:DWORD, uFmt:DWORD
GetAsyncKeyState    PROTO, vKey:DWORD
GetForegroundWindow PROTO
wsprintfA           PROTO C :DWORD, :DWORD, :VARARG

; ---- gdi32 ----
CreateSolidBrush    PROTO, crColor:DWORD
CreatePen           PROTO, iStyle:DWORD, cWidth:DWORD, crColor:DWORD
CreateFontA         PROTO, nHeight:SDWORD, nWidth:SDWORD, nEsc:SDWORD, nOrient:SDWORD, nWeight:SDWORD,
                           fItalic:DWORD, fUnder:DWORD, fStrike:DWORD, dwCharSet:DWORD, dwOutPrec:DWORD,
                           dwClipPrec:DWORD, dwQual:DWORD, dwPitch:DWORD, lpFace:DWORD
GetStockObject      PROTO, fnObject:DWORD
SelectObject        PROTO, hDC:DWORD, hObject:DWORD
DeleteObject        PROTO, hObject:DWORD
DeleteDC            PROTO, hDC:DWORD
CreateCompatibleDC      PROTO, hDC:DWORD
CreateCompatibleBitmap  PROTO, hDC:DWORD, nW:SDWORD, nH:SDWORD
BitBlt              PROTO, hdcDest:DWORD, xD:SDWORD, yD:SDWORD, wD:SDWORD, hD:SDWORD,
                           hdcSrc:DWORD, xS:SDWORD, yS:SDWORD, rop:DWORD
StretchBlt          PROTO, hdcDest:DWORD, xD:SDWORD, yD:SDWORD, wD:SDWORD, hD:SDWORD,
                           hdcSrc:DWORD, xS:SDWORD, yS:SDWORD, wS:SDWORD, hS:SDWORD, rop:DWORD
SetStretchBltMode   PROTO, hDC:DWORD, iMode:DWORD
Ellipse             PROTO, hDC:DWORD, nLeft:SDWORD, nTop:SDWORD, nRight:SDWORD, nBottom:SDWORD
MoveToEx            PROTO, hDC:DWORD, xP:SDWORD, yP:SDWORD, lpPoint:DWORD
LineTo              PROTO, hDC:DWORD, xP:SDWORD, yP:SDWORD
SetBkMode           PROTO, hDC:DWORD, iMode:DWORD
SetTextColor        PROTO, hDC:DWORD, crColor:DWORD
