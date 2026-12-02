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

; Phase 1 - Module 3
; Level Map and Tile Drawing
; Derived from supplied Mario Engine source

map_original:

    ; Row 0
    times 60 db TILE_SKY

    ; Row 1
    times 60 db TILE_SKY

    ; Row 2
    times 55 db 0
    db 12,0,0,0,0

    ; Row 3
    db 0,0,0,0,0,0,0,0,0,0,0,0,11,11,11,0,0,0,0,0
    db 0,0,0,0,0,0,2,2,3,2,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0,0

    ; Row 4
    times 55 db 0
    db 12,0,0,0,0

    ; Row 5
    times 52 db 0
    db 10,0,0,12,0,0,0,0

    ; Row 6
    db 0,0,0,0,0,0,3,0,0,2,4,2,3,2,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,11,11,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,10,10,0,0,12,0,0,0,0

    ; Row 7
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,6,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,10,10,10,0,12,0,0,0,0

    ; Row 8
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6,7,0,0
    db 0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6,7
    db 0,0,0,0,0,0,0,0,0,10,10,10,10,0,0,12,0,0,0,0

    ; Row 9
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,9,0,0
    db 0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,9
    db 0,0,0,0,0,0,0,0,0,10,10,10,10,10,0,0,10,0,0,0

    ; Row 10
    times 26 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 16 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 14 db TILE_GROUND

    ; Row 11
    times 26 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 16 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 14 db TILE_GROUND

map_working:
    times MAP_COLS*MAP_ROWS db 0

ResetMap:
    push ax
    push cx
    push si
    push di
    push es

    push ds
    pop es

    mov si, map_original
    mov di, map_working
    mov cx, MAP_COLS*MAP_ROWS

    cld
    rep movsb

    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

IsSolidTile:
    cmp al, TILE_GROUND
    jb .passable
    cmp al, TILE_STAIR
    ja .passable

    stc
    ret

.passable:
    clc
    ret

DrawBox:
    push ax
    xor ah, ah

    push bx
    push dx
    push cx
    push si
    push ax

    call FillRect

    pop ax
    ret

DrawOutlinedBox:
    push ax
    push bx
    push cx
    push dx
    push si

    push ax

    mov cx, 16
    mov si, 16
    mov al, 0
    call DrawBox

    pop ax

    inc bx
    inc dx
    mov cx, 14
    mov si, 14
    call DrawBox

    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

tile_draw_table:
    dw DrawTile.t_sky
    dw DrawTile.t_ground
    dw DrawTile.t_brick
    dw DrawTile.t_qblock
    dw DrawTile.t_qblock
    dw DrawTile.t_empty
    dw DrawTile.t_pipe_top
    dw DrawTile.t_pipe_top
    dw DrawTile.t_pipe_body
    dw DrawTile.t_pipe_body
    dw DrawTile.t_stair
    dw DrawTile.t_coin
    dw DrawTile.t_flag

DrawTile:
    push ax
    push bx
    push cx
    push dx
    push si

    cmp bx, -16
    jle near .dt_done
    cmp bx, SCREEN_W
    jge near .dt_done

    xor ah, ah
    cmp ax, TILE_FLAG
    ja near .t_sky

    mov si, ax
    shl si, 1
    jmp [tile_draw_table+si]

.t_sky:
    mov cx, 16
    mov si, 16
    mov al, COL_SKY
    call DrawBox
    jmp .dt_done

.t_ground:
    mov cx, 16
    mov si, 16
    mov al, COL_GROUND
    call DrawBox

    mov cx, 16
    mov si, 4
    mov al, COL_PIPE
    call DrawBox

    mov cx, 16
    mov si, 1
    mov al, 0
    call DrawBox
    jmp .dt_done

.t_brick:
    mov al, COL_BRICK
    call DrawOutlinedBox
    jmp .dt_done

.t_qblock:
    mov al, 14
    call DrawOutlinedBox

    add bx, 6
    add dx, 4
    mov cx, 4
    mov si, 2
    mov al, COL_GROUND
    call DrawBox

    add bx, 2
    add dx, 2
    mov cx, 2
    mov si, 3
    call DrawBox

    add dx, 4
    mov cx, 2
    mov si, 2
    call DrawBox

    jmp .dt_done

.t_empty:
    mov al, COL_GROUND
    call DrawOutlinedBox
    jmp .dt_done

.t_pipe_top:
    mov al, COL_PIPE
    call DrawOutlinedBox
    jmp .dt_done

.t_pipe_body:
    mov cx, 16
    mov si, 16
    mov al, COL_SKY
    call DrawBox

    add bx, 1
    mov cx, 14
    mov si, 16
    mov al, 0
    call DrawBox

    add bx, 1
    mov cx, 12
    mov si, 16
    mov al, COL_PIPE
    call DrawBox
    jmp .dt_done

.t_stair:
    mov al, 7
    call DrawOutlinedBox
    jmp .dt_done

.t_coin:
    mov cx, 16
    mov si, 16
    mov al, COL_SKY
    call DrawBox

    add bx, 5
    add dx, 3
    mov cx, 6
    mov si, 10
    mov al, 0
    call DrawBox

    add bx, 1
    add dx, 1
    mov cx, 4
    mov si, 8
    mov al, 14
    call DrawBox
    jmp .dt_done

.t_flag:
    mov cx, 16
    mov si, 16
    mov al, COL_SKY
    call DrawBox

    add bx, 7
    mov cx, 2
    mov si, 16
    mov al, COL_TEXT
    call DrawBox

.dt_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

RenderLevel:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    xor bx, bx
    mov dx, VISIBLE_H
    mov cx, SCREEN_W
    mov si, 8
    mov al, 0
    call DrawBox

    mov ax, [camera_x]
    mov cx, ax
    shr cx, 4
    and ax, 0Fh
    neg ax

    mov [rl_start_x], ax
    mov [rl_start_col], cx

    mov di, 1

.row_loop:
    cmp di, MAP_ROWS
    jge .rl_done

    mov si, di
    shl si, 6
    mov ax, di
    shl ax, 2
    sub si, ax
    add si, [rl_start_col]

    mov dx, di
    shl dx, 4

    mov bx, [rl_start_x]
    mov cx, VISIBLE_COLS+1

.col_loop:
    mov al, [map_working+si]
    call DrawTile

    inc si
    add bx, TILE_SIZE
    loop .col_loop

    inc di
    jmp .row_loop

.rl_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

rl_start_x      dw 0
rl_start_col    dw 0

; Phase 2 - Module 4
; Sprites
; Derived from supplied Mario Engine source

DrawSprite16:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    cmp bx,-16
    jle near .ds_done

    cmp bx,SCREEN_W
    jge near .ds_done

    mov [ds_flip],al
    mov [ds_base_x],bx
    mov [ds_curr_y],dx

    mov cx,16

.row_loop:
    push cx

    mov bx,[ds_base_x]
    xor di,di

.col_loop:
    push bx
    mov bx,si

    cmp byte [ds_flip],0
    je .no_flip

    mov ax,15
    sub ax,di
    add bx,ax
    mov al,[bx]
    jmp .got_pixel

.no_flip:
    mov al,[bx+di]

.got_pixel:
    pop bx

    cmp al,0
    je .next_col

    xor ah,ah

    push bx
    push word [ds_curr_y]
    push ax

    call PutPixel

.next_col:
    inc bx
    inc di

    cmp di,16
    jb .col_loop

    add si,16
    inc word [ds_curr_y]

    pop cx
    loop .row_loop

.ds_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

ds_flip: db 0
ds_base_x: dw 0
ds_curr_y: dw 0

; Small Mario standing

spr_mario_small_stand:
    db 0,0,0,0,0,4,4,4,4,4,0,0,0,0,0,0
    db 0,0,0,0,4,4,4,4,4,4,4,4,4,0,0,0
    db 0,0,0,0,6,6,6,43,43,8,43,0,0,0,0,0
    db 0,0,0,6,43,6,43,43,43,8,43,43,43,0,0,0
    db 0,0,0,6,43,6,6,43,43,43,6,43,43,43,0,0
    db 0,0,0,6,6,43,43,43,43,6,6,6,6,0,0,0
    db 0,0,0,0,0,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,0,4,4,1,4,4,4,0,0,0,0,0,0
    db 0,0,0,4,4,4,1,4,4,1,4,4,4,0,0,0
    db 0,0,4,4,4,4,1,1,1,1,4,4,4,4,0,0
    db 0,0,43,43,4,1,14,1,1,14,1,4,43,43,0,0
    db 0,0,43,43,43,1,1,1,1,1,1,43,43,43,0,0
    db 0,0,43,43,1,1,1,1,1,1,1,1,43,43,0,0
    db 0,0,0,0,1,1,1,0,0,1,1,1,0,0,0,0
    db 0,0,0,6,6,6,0,0,0,0,6,6,6,0,0,0
    db 0,0,6,6,6,6,0,0,0,0,6,6,6,6,0,0

; Small Mario running

spr_mario_small_run:
    db 0,0,0,0,0,4,4,4,4,4,0,0,0,0,0,0
    db 0,0,0,0,4,4,4,4,4,4,4,4,4,0,0,0
    db 0,0,0,0,6,6,6,43,43,8,43,0,0,0,0,0
    db 0,0,0,6,43,6,43,43,43,8,43,43,43,0,0,0
    db 0,0,0,6,43,6,6,43,43,43,6,43,43,43,0,0
    db 0,0,0,6,6,43,43,43,43,6,6,6,6,0,0,0
    db 0,0,0,0,0,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,4,4,4,1,4,4,1,4,4,0,0,0,0
    db 0,43,43,4,4,4,1,1,1,1,4,4,43,43,0,0
    db 0,43,43,0,1,1,1,14,1,1,1,0,43,43,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,1,1,1,1,0,0,0,1,1,1,1,0,0,0
    db 0,6,6,6,0,0,0,0,0,0,6,6,6,0,0,0
    db 0,6,6,0,0,0,0,0,0,0,0,6,6,6,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Small Mario jumping

spr_mario_small_jump:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,43,43,43
    db 0,0,0,0,0,4,4,4,4,4,0,0,0,43,43,43
    db 0,0,0,0,4,4,4,4,4,4,4,4,4,4,4,0
    db 0,0,0,0,6,6,6,43,43,8,43,0,4,4,0,0
    db 0,0,0,6,43,6,43,43,43,8,43,43,43,0,0,0
    db 0,0,0,6,43,6,6,43,43,43,6,43,43,43,0,0
    db 0,0,0,6,6,43,43,43,43,6,6,6,6,0,0,0
    db 0,0,0,0,0,43,43,43,43,43,43,43,0,0,0,0
    db 0,4,4,4,4,4,1,4,4,4,1,4,0,0,0,0
    db 43,43,4,4,4,1,1,1,1,1,1,0,0,0,0,0
    db 43,43,0,1,1,1,14,1,1,14,1,1,0,0,0,0
    db 0,0,1,1,1,1,1,1,1,1,1,1,1,6,0,0
    db 0,6,1,1,1,1,1,1,1,1,1,1,1,6,0,0
    db 0,6,6,0,0,0,0,0,0,0,1,1,1,6,0,0
    db 0,6,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Super Mario upper body

spr_super_top:
    db 0,0,0,0,0,4,4,4,4,4,4,0,0,0,0,0
    db 0,0,0,0,4,4,4,4,4,4,4,4,4,4,0,0
    db 0,0,0,0,6,6,6,43,43,8,43,0,0,0,0,0
    db 0,0,0,6,43,6,43,43,43,8,43,43,43,0,0,0
    db 0,0,0,6,43,6,6,43,43,43,6,43,43,43,0,0
    db 0,0,0,6,6,43,43,43,43,6,6,6,6,0,0,0
    db 0,0,0,0,0,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,0,4,4,4,1,4,4,4,0,0,0,0,0
    db 0,0,0,4,4,4,4,1,4,4,4,4,0,0,0,0
    db 0,0,4,4,4,4,4,1,1,4,4,4,4,0,0,0
    db 0,0,4,4,4,4,1,1,1,1,4,4,4,0,0,0
    db 0,0,43,43,4,4,1,1,1,1,4,4,43,43,0,0
    db 0,0,43,43,43,1,14,1,1,14,1,43,43,43,0,0
    db 0,0,43,43,43,1,1,1,1,1,1,43,43,43,0,0
    db 0,0,0,43,1,1,1,1,1,1,1,1,43,0,0,0
    db 0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0

; Super Mario standing legs

spr_super_bot_stand:
    db 0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,0,0,1,1,1,1,0,0,1,1,1,1,0,0,0
    db 0,0,0,1,1,1,1,0,0,1,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,1,1,1,0,0,0,0,1,1,1,0,0,0
    db 0,0,0,6,6,6,0,0,0,0,6,6,6,0,0,0
    db 0,0,6,6,6,6,0,0,0,0,6,6,6,6,0,0
    db 0,0,6,6,6,6,0,0,0,0,6,6,6,6,0,0
    db 0,6,6,6,6,6,0,0,0,0,6,6,6,6,6,0
    db 0,6,6,6,6,6,0,0,0,0,6,6,6,6,6,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Super Mario running legs

spr_super_bot_run:
    db 0,0,0,0,1,1,1,1,1,1,1,1,0,0,0,0
    db 0,0,0,1,1,1,1,1,1,1,1,1,1,0,0,0
    db 0,0,1,1,1,1,0,0,0,1,1,1,1,0,0,0
    db 0,0,1,1,1,0,0,0,0,0,1,1,1,1,0,0
    db 0,1,1,1,0,0,0,0,0,0,0,1,1,1,0,0
    db 0,1,1,0,0,0,0,0,0,0,0,0,1,1,0,0
    db 0,6,6,0,0,0,0,0,0,0,0,0,6,6,6,0
    db 6,6,6,0,0,0,0,0,0,0,0,0,6,6,6,6
    db 6,6,0,0,0,0,0,0,0,0,0,0,0,6,6,6
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Goomba walking sprite

spr_goomba_walk:
    db 0,0,0,0,0,0,6,6,6,6,0,0,0,0,0,0
    db 0,0,0,0,0,6,6,6,6,6,6,0,0,0,0,0
    db 0,0,0,0,6,6,6,6,6,6,6,6,0,0,0,0
    db 0,0,0,6,6,6,6,6,6,6,6,6,6,0,0,0
    db 0,0,6,6,8,6,6,6,6,6,6,8,6,6,0,0
    db 0,6,6,6,15,8,6,6,6,6,8,15,6,6,6,0
    db 0,6,6,6,15,8,6,6,6,6,8,15,6,6,6,0
    db 6,6,6,6,15,15,6,6,6,6,15,15,6,6,6,6
    db 6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
    db 0,6,6,6,6,6,6,6,6,6,6,6,6,6,6,0
    db 0,0,0,0,43,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,43,43,43,43,43,43,43,43,43,43,0,0,0
    db 0,0,0,43,43,43,43,43,43,43,43,43,43,0,0,0
    db 0,0,8,8,8,8,0,0,0,0,8,8,8,8,0,0
    db 0,8,8,8,8,8,0,0,0,0,8,8,8,8,8,0
    db 0,8,8,8,8,0,0,0,0,0,0,8,8,8,8,0

; Goomba flat sprite

spr_goomba_flat:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,6,6,6,6,6,6,6,6,6,6,6,6,0,0
    db 6,6,6,8,8,6,6,6,6,6,6,8,8,6,6,6
    db 6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6
    db 0,0,43,43,43,43,43,43,43,43,43,43,0,0,0,0
    db 0,8,8,8,8,0,0,0,0,0,0,8,8,8,8,0
    db 0,8,8,8,8,0,0,0,0,0,0,8,8,8,8,0

; Koopa walking sprite

spr_koopa_walk:
    db 0,0,0,0,0,0,0,0,14,14,14,0,0,0,0,0
    db 0,0,0,0,0,0,0,14,14,15,8,14,0,0,0,0
    db 0,0,0,0,0,0,0,14,14,15,8,14,14,0,0,0
    db 0,0,0,0,2,2,2,0,14,14,14,14,14,0,0,0
    db 0,0,0,2,10,2,10,2,0,14,14,0,0,0,0,0
    db 0,0,2,10,2,10,2,10,2,14,0,0,0,0,0,0
    db 0,2,10,2,10,2,10,2,10,2,0,0,0,0,0,0
    db 0,2,2,10,2,10,2,10,2,2,0,0,0,0,0,0
    db 0,15,2,2,2,2,2,2,2,15,0,0,0,0,0,0
    db 0,15,15,15,15,15,15,15,15,15,0,0,0,0,0,0
    db 0,0,14,14,14,0,0,14,14,14,0,0,0,0,0,0
    db 0,0,14,14,0,0,0,0,14,14,0,0,0,0,0,0
    db 0,6,6,6,0,0,0,0,6,6,6,0,0,0,0,0
    db 6,6,6,6,0,0,0,0,6,6,6,6,0,0,0,0
    db 6,6,6,6,0,0,0,0,6,6,6,6,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Koopa shell

spr_koopa_shell:
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,2,2,2,2,2,2,0,0,0,0,0
    db 0,0,0,2,2,10,2,10,2,10,2,2,2,0,0,0
    db 0,0,2,10,2,10,2,10,2,10,2,10,2,2,0,0
    db 0,2,10,2,10,2,10,2,10,2,10,2,10,2,2,0
    db 0,2,2,10,2,10,2,10,2,10,2,10,2,2,2,0
    db 2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2
    db 15,15,2,2,2,2,2,2,2,2,2,2,2,2,15,15
    db 0,15,15,15,15,15,15,15,15,15,15,15,15,15,15,0
    db 0,0,15,15,15,15,15,15,15,15,15,15,15,15,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Mushroom power-up sprite

spr_mushroom:
    db 0,0,0,0,0,0,4,4,4,4,0,0,0,0,0,0
    db 0,0,0,0,4,4,15,15,15,15,4,4,0,0,0,0
    db 0,0,0,4,4,15,15,15,15,15,15,4,4,0,0,0
    db 0,0,4,15,4,15,15,15,15,15,15,4,15,4,0,0
    db 0,4,15,15,4,4,15,15,15,15,4,4,15,15,4,0
    db 0,4,15,15,4,4,4,4,4,4,4,4,15,15,4,0
    db 4,4,15,4,4,4,4,4,4,4,4,4,4,15,4,4
    db 4,4,4,4,4,4,15,15,15,15,4,4,4,4,4,4
    db 4,4,4,4,4,15,15,15,15,15,15,4,4,4,4,4
    db 0,4,4,4,4,4,15,15,15,15,4,4,4,4,4,0
    db 0,0,0,0,43,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,43,43,8,43,43,43,43,8,43,43,0,0,0
    db 0,0,0,43,43,8,43,43,43,43,8,43,43,0,0,0
    db 0,0,0,43,43,43,43,43,43,43,43,43,43,0,0,0
    db 0,0,0,0,43,43,43,43,43,43,43,43,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0

; Draw Mario

DrawMario:
    push ax
    push bx
    push dx
    push si

    mov ax,[invuln_timer]
    cmp ax,0
    je .calc_screen_pos

    test ax,0004h
    jnz .dm_done

.calc_screen_pos:
    mov bx,[mario_x]
    sub bx,[camera_x]

    mov dx,[mario_y]
    shr dx,8

    mov al,[facing]

    cmp byte [form],0
    jne .draw_super

    sub dx,SMALL_H

    mov si,spr_mario_small_stand

    cmp byte [pose],1
    jne .chk_small_jump

    mov si,spr_mario_small_run
    jmp .render_small

.chk_small_jump:
    cmp byte [pose],2
    jne .render_small

    mov si,spr_mario_small_jump

.render_small:
    call DrawSprite16
    jmp .dm_done

.draw_super:
    sub dx,SUPER_H

    mov si,spr_super_top
    call DrawSprite16

    add dx,TILE_SIZE

    mov si,spr_super_bot_stand

    cmp byte [pose],0
    je .render_super_bot

    mov si,spr_super_bot_run

.render_super_bot:
    call DrawSprite16

.dm_done:
    pop si
    pop dx
    pop bx
    pop ax
    ret

; Draw enemies

DrawEnemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov di,enemies
    mov cx,MAX_ENEMIES

.enemy_loop:
    mov al,[di+EN_TYPE]

    cmp al,ENEMY_NONE
    je near .next_enemy

    mov bx,[di+EN_X]
    sub bx,[camera_x]

    mov dx,[di+EN_Y]
    sub dx,TILE_SIZE

    cmp al,ENEMY_GOOMBA
    je .draw_goomba

    cmp al,ENEMY_KOOPA
    je .draw_koopa

    cmp al,ENEMY_SHELL
    je .draw_shell

    jmp .next_enemy

.draw_goomba:
    mov si,spr_goomba_walk

    cmp byte [di+EN_STATE],ENS_FLAT
    jne .render_goomba

    mov si,spr_goomba_flat

.render_goomba:
    xor al,al

    call DrawSprite16
    jmp .next_enemy

.draw_koopa:
    mov si,spr_koopa_walk
    mov al,[di+EN_DIR]

    call DrawSprite16
    jmp .next_enemy

.draw_shell:
    mov si,spr_koopa_shell
    xor al,al

    call DrawSprite16

.next_enemy:
    add di,EN_SIZE
    loop .enemy_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Phase 2 - Module 5
; Frame Buffer and Block Operations
; Derived from supplied Mario Engine source

FlipBackBuffer:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax,VIDEO_SEG
    mov es,ax

    mov ax,[fb_seg]
    mov ds,ax

    mov si,HUD_HEIGHT*SCREEN_W
    mov di,si

    mov cx,(VISIBLE_H-HUD_HEIGHT)*SCREEN_W/2

    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

FlipFullBuffer:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax,VIDEO_SEG
    mov es,ax

    mov ax,[fb_seg]
    mov ds,ax

    xor si,si
    xor di,di

    mov cx,SCREEN_W*SCREEN_H/2

    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

; Phase 2 - Module 6
; Camera and Scrolling
; Derived from supplied Mario Engine source

ScrollScreenLeft:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    mov ax,[fb_seg]
    mov ds,ax
    mov es,ax

    mov di,HUD_HEIGHT*SCREEN_W
    mov bx,VISIBLE_H-HUD_HEIGHT

.shift_row:
    mov si,di
    add si,cx

    push cx

    mov dx,SCREEN_W
    sub dx,cx
    mov cx,dx

    cld
    rep movsb

    pop cx

    add di,cx
    dec bx
    jnz .shift_row

    pop es
    pop ds

    mov ax,[camera_x]
    mov cx,ax

    shr cx,4
    and ax,0fh
    neg ax

    add cx,VISIBLE_COLS-1
    add ax,(VISIBLE_COLS-1)*TILE_SIZE

    mov [rl_start_x],ax
    mov [rl_start_col],cx

    mov di,1

.edge_row_loop:
    cmp di,MAP_ROWS
    jge .ssl_done

    mov si,di
    shl si,6

    mov ax,di
    shl ax,2
    sub si,ax

    add si,[rl_start_col]

    mov dx,di
    shl dx,4

    mov bx,[rl_start_x]

    mov al,[map_working+si]
    call DrawTile

    inc si
    add bx,TILE_SIZE

    mov al,[map_working+si]
    call DrawTile

    inc di
    jmp .edge_row_loop

.ssl_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
    ; Module 7 - Part A: Keyboard key-state operations

ClearKeys:
    push ax
    push cx
    push di
    push es

    push ds
    pop es

    mov di,key_state
    mov cx,128
    xor al,al

    cld
    rep stosb

    mov byte [key_extended],0

    pop es
    pop di
    pop cx
    pop ax
    ret

IsKeyDown:
    push bx

    xor bh,bh
    mov bl,al
    and bl,7Fh

    cmp byte [key_state+bx],0

    pop bx
    ret

; Module 7 - Part B: Keyboard interrupt handling
; Updated for keyboard and timer interrupts

InstallHandlers:
    push ax
    push bx
    push dx
    push es

    mov ax,3509h
    int 21h

    mov [old_int09],bx
    mov [old_int09+2],es

    mov ax,3508h
    int 21h

    mov [old_int08],bx
    mov [old_int08+2],es

    call ClearKeys

    cli

    mov ax,2509h
    mov dx,KeyboardISR
    int 21h

    mov ax,2508h
    mov dx,TimerISR
    int 21h

    sti

    pop es
    pop dx
    pop bx
    pop ax
    ret

KeyboardISR:
    push ax
    push bx
    push ds

    push cs
    pop ds

    in al,60h

    cmp al,0E0h
    jne .not_e0

    mov byte [key_extended],1
    jmp .eoi

.not_e0:
    mov byte [key_extended],0

    test al,80h
    jnz .key_released

    xor bh,bh
    mov bl,al
    and bl,7Fh

    mov byte [key_state+bx],1
    jmp .eoi

.key_released:
    xor bh,bh
    mov bl,al
    and bl,7Fh

    mov byte [key_state+bx],0

.eoi:
    in al,61h
    mov ah,al
    or al,80h
    out 61h,al

    mov al,ah
    out 61h,al

    mov al,20h
    out 20h,al

    pop ds
    pop bx
    pop ax
    iret

; Module 8: Timer and Game Clock
; Reorganized from the supplied Mario source

TimerISR:
    push ds

    push cs
    pop ds

    inc word [tick_count]

    pop ds

    jmp far [cs:old_int08]

WaitNextFrame:
    push ax

.spin:
    hlt

    mov ax,[tick_count]
    cmp ax,[last_tick]
    je .spin

    mov [last_tick],ax

    inc byte [sec_ticks]

    cmp byte [sec_ticks],TICKS_PER_SEC
    jb .wnf_done

    mov byte [sec_ticks],0

    cmp word [time_left],0
    je .wnf_done

    dec word [time_left]

.wnf_done:
    pop ax
    ret

; Restore original interrupt handlers

RestoreHandlers:
    push ax
    push dx
    push ds

    cli

    mov dx,[cs:old_int09]
    mov ds,[cs:old_int09+2]

    mov ax,2509h
    int 21h

    mov dx,[cs:old_int08]
    mov ds,[cs:old_int08+2]

    mov ax,2508h
    int 21h

    sti

    pop ds
    pop dx
    pop ax
    ret

; Temporary phase test entry point

start:
    push cs
    pop ds
    cld

    call PhaseTestBuffer
    jnc .buffer_ready
    jmp PhaseTestNoMemory

.buffer_ready:
    call SetVideoMode
    call ResetMap
    call InstallHandlers
    call PhaseTestClear
    call RenderLevel
    call DrawMario

.loop:
    call WaitNextFrame

    mov al,SC_ESC
    call IsKeyDown
    jz .show_keys

    jmp PhaseTestExit

.show_keys:
    xor si,si
    xor bx,bx

.indicator:
    mov al,[phase_test_keys+si]
    call IsKeyDown

    mov ax,COL_HUD
    jz .draw

    mov ax,COL_TEXT

.draw:
    push bx
    push 0
    push 40
    push HUD_HEIGHT
    push ax

    call FillRect

    add bx,40
    inc si

    cmp si,4
    jb .indicator

    ; Timer activity indicator

    push 160
    push 0
    push 160
    push HUD_HEIGHT
    push COL_HUD

    call FillRect

    mov ax,[tick_count]
    and ax,007Fh
    add ax,160

    push ax
    push 0
    push 8
    push HUD_HEIGHT
    push COL_TEXT

    call FillRect

    call FlipFullBuffer
    jmp .loop

phase_test_keys:
    db SC_LEFT,SC_RIGHT,SC_LSHIFT,SC_SPACE

PhaseTestExit:
    call RestoreHandlers
    call SetTextMode

    mov ax,4C00h
    int 21h

PhaseTestBuffer:
    mov ax,cs
    add ax,1000h
    jc .fail

    mov [fb_seg],ax

    add ax,0FA0h
    jc .fail

    cmp ax,[cs:2]
    ja .fail

    clc
    ret

.fail:
    stc
    ret

PhaseTestClear:
    push ax
    push cx
    push di
    push es

    mov es,[fb_seg]

    xor di,di
    xor ax,ax

    mov cx,SCREEN_W*SCREEN_H/2

    cld
    rep stosw

    pop es
    pop di
    pop cx
    pop ax
    ret

PhaseTestNoMemory:
    mov dx,phase_no_memory_msg
    mov ah,09h
    int 21h

    mov ax,4C01h
    int 21h

phase_no_memory_msg:
    db 'Not enough DOS memory for frame buffer.$'
