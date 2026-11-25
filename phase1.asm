; Phase 1 - Module 1
; Program Skeleton and Build Setup
; Derived from supplied Mario Engine source

ORG 100h
jmp start

; Screen and level constants

VIDEO_SEG       EQU 0A000h
SCREEN_W        EQU 320
SCREEN_H        EQU 200
TILE_SIZE       EQU 16
HUD_HEIGHT      EQU 16
VISIBLE_H       EQU 192
VISIBLE_COLS    EQU 20
MAP_COLS        EQU 60
MAP_ROWS        EQU 12
LEVEL_W_PX      EQU 960
CAMERA_MAX      EQU 640
CAMERA_FOLLOW_X EQU 160
START_X         EQU 32
START_Y         EQU 10*TILE_SIZE
PIT_Y           EQU 192
LEFT_BEHIND     EQU 32
ACTIVATE_DIST   EQU 16

; Sprite sizes

SMALL_H         EQU 16
SUPER_H         EQU 32
HIT_W           EQU 12

; Tile codes

TILE_SKY        EQU 0
TILE_GROUND     EQU 1
TILE_BRICK      EQU 2
TILE_QCOIN      EQU 3
TILE_QMUSH      EQU 4
TILE_EMPTY      EQU 5
TILE_PIPE_TL    EQU 6
TILE_PIPE_TR    EQU 7
TILE_PIPE_BL    EQU 8
TILE_PIPE_BR    EQU 9
TILE_STAIR      EQU 10
TILE_COIN       EQU 11
TILE_FLAG       EQU 12

; Colours

COL_SKY         EQU 9
COL_GROUND      EQU 6
COL_BRICK       EQU 4
COL_PIPE        EQU 2
COL_HERO        EQU 12
COL_ENEMY       EQU 5
COL_TEXT        EQU 15
COL_HUD         EQU 1

; Keyboard scan codes

SC_ESC          EQU 01h
SC_ENTER        EQU 1Ch
SC_P            EQU 19h
SC_LSHIFT       EQU 2Ah
SC_SPACE        EQU 39h
SC_UP           EQU 48h
SC_DOWN         EQU 50h
SC_LEFT         EQU 4Bh
SC_RIGHT        EQU 4Dh

; Physics constants

WALK_ACCEL      EQU 0020h
FRICTION        EQU 0010h
MAX_WALK        EQU 0180h
MAX_RUN         EQU 0280h
GRAVITY         EQU 0040h
JUMP_START      EQU 0FA80h
JUMP_CUTOFF     EQU 0FE00h
MAX_FALL        EQU 0400h
STOMP_BOUNCE    EQU 0FD00h
GOOMBA_SPEED    EQU 0080h
KOOPA_SPEED     EQU 00C0h
SHELL_SPEED     EQU 0300h
MUSHROOM_SPEED  EQU 0100h

; Game limits

START_LIVES     EQU 3
MAX_LIVES       EQU 99
LEVEL_TIME      EQU 300
COINS_FOR_LIFE  EQU 100
MAX_HP          EQU 2
MAX_ENEMIES     EQU 8
MAX_SCORE_HI    EQU 000Fh
MAX_SCORE_LO    EQU 423Fh

; Score points

PTS_COIN        EQU 200
PTS_KICK        EQU 400
PTS_SHELL_KILL  EQU 500
PTS_MUSHROOM    EQU 1000
PTS_BRICK       EQU 50
PTS_PER_SECOND  EQU 50
STOMP_MAX       EQU 10

; Timing constants

FRAME_RATE      EQU 30
TICKS_PER_SEC   EQU FRAME_RATE
INVULN_FRAMES   EQU 2*FRAME_RATE
FLAT_FRAMES     EQU FRAME_RATE
KICK_GRACE      EQU 8
DEATH_FRAMES    EQU FRAME_RATE*3/2
LIFELOST_FRAMES EQU 2*FRAME_RATE
SLIDE_FRAMES    EQU FRAME_RATE
WALK_FRAMES     EQU FRAME_RATE
DEATH_HOP       EQU 48

; Game states

STATE_TITLE     EQU 0
STATE_PLAYING   EQU 1
STATE_PAUSED    EQU 2
STATE_DYING     EQU 3
STATE_LIFELOST  EQU 4
STATE_WIN       EQU 5
STATE_LEVELDONE EQU 6
STATE_GAMEOVER  EQU 7
STATE_EXIT      EQU 8

; Enemy types

ENEMY_NONE      EQU 0
ENEMY_GOOMBA    EQU 1
ENEMY_KOOPA     EQU 2
ENEMY_SHELL     EQU 3

; Enemy states

ENS_WAIT        EQU 0
ENS_WALK        EQU 1
ENS_FLAT        EQU 2
ENS_SHELL_STILL EQU 3
ENS_SHELL_SLIDE EQU 4

; Enemy record layout

EN_TYPE         EQU 0
EN_STATE        EQU 1
EN_X            EQU 2
EN_Y            EQU 4
EN_SPEED        EQU 6
EN_DIR          EQU 8
EN_TIMER        EQU 9
EN_VY           EQU 10
EN_SIZE         EQU 12

; Mario variables

mario_x         dw START_X
mario_x_sub     db 0
mario_y         dw START_Y*256
mario_vx        dw 0
mario_vy        dw 0
facing          db 0
on_ground       db 0
form            db 0
hp              db 1
invuln_timer    dw 0
stomp_chain     db 0
pose            db 0

; Camera variables

camera_x        dw 0
prev_camera_x   dw 0
need_redraw     db 1
prev_mario_x    dw START_X
prev_mario_y    dw START_Y

; Score and status

score_lo        dw 0
score_hi        dw 0
coins           db 0
lives           db START_LIVES

; Clock variables

time_left       dw LEVEL_TIME
tick_count      dw 0
last_tick       dw 0
sec_ticks       db 0

; Keyboard variables

key_state       times 128 db 0
key_extended    db 0

; Interrupt vectors

old_int09       dd 0
old_int08       dd 0

; Game control variables

game_state      db STATE_TITLE
fb_seg          dw 0
menu_choice     db 0
win_timer       dw 0
death_timer     dw 0

; Enemy records

enemies         times MAX_ENEMIES*EN_SIZE db 0

; Score tables

stomp_points    dw 100,200,400,500,800,1000,2000,4000,5000,8000
flag_points     dw 5000,2000,800,400,100
flag_zone       db 0,0,0,0,1,2,3,3,4,4,4,4

; Phase 1 - Module 2
; Video Mode and Colours
; Derived from supplied Mario Engine source

SetVideoMode:
    push ax
    mov ax, 0013h
    int 10h
    pop ax
    ret

SetTextMode:
    push ax
    mov ax, 0003h
    int 10h
    pop ax
    ret

PutPixel:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx
    push di
    push es

    mov bx, [bp+8]
    mov dx, [bp+6]
    mov al, [bp+4]

    cmp bx, 0
    jl .pp_done
    cmp bx, SCREEN_W
    jge .pp_done
    cmp dx, 0
    jl .pp_done
    cmp dx, SCREEN_H
    jge .pp_done

    mov di, dx
    shl di, 8
    shl dx, 6
    add di, dx
    add di, bx

    mov es, [fb_seg]
    mov [es:di], al

.pp_done:
    pop es
    pop di
    pop dx
    pop bx
    pop ax
    pop bp
    ret 6

FillRect:
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push es

    mov bx, [bp+12]
    mov dx, [bp+10]
    mov si, [bp+8]
    mov cx, [bp+6]
    mov al, [bp+4]

    cmp dx, SCREEN_H
    jge near .fr_done
    cmp dx, 0
    jge .fr_chk_bot
    add cx, dx
    xor dx, dx

.fr_chk_bot:
    cmp cx, 0
    jle near .fr_done
    mov di, dx
    add di, cx
    cmp di, SCREEN_H
    jle .fr_clip_x
    mov cx, SCREEN_H
    sub cx, dx

.fr_clip_x:
    cmp bx, SCREEN_W
    jge near .fr_done
    cmp bx, 0
    jge .fr_chk_right
    add si, bx
    xor bx, bx

.fr_chk_right:
    cmp si, 0
    jle near .fr_done
    mov di, bx
    add di, si
    cmp di, SCREEN_W
    jle .fr_draw
    mov si, SCREEN_W
    sub si, bx

.fr_draw:
    mov di, dx
    shl di, 8
    shl dx, 6
    add di, dx
    add di, bx

    mov es, [fb_seg]
    cld

.fr_row:
    push cx
    push di
    mov cx, si
    rep stosb
    pop di
    pop cx
    add di, SCREEN_W
    loop .fr_row

.fr_done:
    pop es
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 10

; Temporary Module 2 entry point

start:
    push cs
    pop ds
    cld

    mov word [fb_seg], VIDEO_SEG
    call SetVideoMode

    push 0
    push 0
    push SCREEN_W
    push SCREEN_H
    push COL_SKY
    call FillRect

    push 100
    push 70
    push 120
    push 60
    push COL_PIPE
    call FillRect

    push 10
    push 10
    push COL_TEXT
    call PutPixel

    xor ah, ah
    int 16h

    call SetTextMode

    mov ax, 4C00h
    int 21h
