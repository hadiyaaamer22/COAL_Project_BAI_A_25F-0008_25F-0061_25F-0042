; Phase 5
; Derived from the supplied Mario archive and the prior 15-module refactor.
; Not independently authored work; keep attribution.
; Module 1: Program Skeleton and Build Setup
ORG 100h
jmp start                       ; skip the data below, start running at "start"
; ============================================================
; =====  CONSTANTS =====
; ============================================================

; ---- screen and level ----
VIDEO_SEG       EQU 0A000h      ; the screen lives here in memory (VGA mode 13h)
SCREEN_W        EQU 320         ; screen is 320 pixels wide
SCREEN_H        EQU 200         ; screen is 200 pixels tall
TILE_SIZE       EQU 16          ; every tile and sprite is 16 x 16 pixels
HUD_HEIGHT      EQU 16          ; top 16 pixels show score, coins, time (map row 0)
VISIBLE_H       EQU 192         ; game area height = 12 rows x 16 pixels
VISIBLE_COLS    EQU 20          ; 20 tiles fit across the screen (20 x 16 = 320)
MAP_COLS        EQU 60          ; the whole level is 60 tiles wide
MAP_ROWS        EQU 12          ; and 12 tiles tall
LEVEL_W_PX      EQU 960         ; level width in pixels (60 x 16)
CAMERA_MAX      EQU 640         ; camera can't go further than this (960 - 320)
CAMERA_FOLLOW_X EQU 160         ; once Mario is past screen x 160, the camera follows
START_X         EQU 32          ; Mario begins at x = 32 in the level
START_Y         EQU 10*TILE_SIZE ; Mario's feet start at y = 160 (top of ground row 10)
PIT_Y           EQU 192         ; if Mario's feet reach y = 192 he fell in a pit
LEFT_BEHIND     EQU 32          ; enemy 32 pixels left of the screen gets removed
ACTIVATE_DIST   EQU 16          ; enemy starts walking 1 tile before it enters the screen

; ---- sprite sizes ----
SMALL_H         EQU 16          ; small Mario is 16 pixels tall
SUPER_H         EQU 32          ; super Mario is 32 pixels tall
HIT_W           EQU 12          ; hitbox is 12 wide (sprite is 16) so hits feel fair

; ---- tile codes ----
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

; ---- colours ----
COL_SKY         EQU 9
COL_GROUND      EQU 6
COL_BRICK       EQU 4
COL_PIPE        EQU 2
COL_HERO        EQU 12
COL_ENEMY       EQU 5
COL_TEXT        EQU 15
COL_HUD         EQU 1

; ---- keyboard scan codes ----
SC_ESC          EQU 01h
SC_ENTER        EQU 1Ch
SC_P            EQU 19h
SC_LSHIFT       EQU 2Ah
SC_SPACE        EQU 39h
SC_UP           EQU 48h
SC_DOWN         EQU 50h
SC_LEFT         EQU 4Bh
SC_RIGHT        EQU 4Dh

; ---- physics (8.8 fixed point) ----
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

; ---- game limits ----
START_LIVES     EQU 3
MAX_LIVES       EQU 99
LEVEL_TIME      EQU 300
COINS_FOR_LIFE  EQU 100
MAX_HP          EQU 2
MAX_ENEMIES     EQU 8
MAX_SCORE_HI    EQU 000Fh
MAX_SCORE_LO    EQU 423Fh

; ---- points ----
PTS_COIN        EQU 200
PTS_KICK        EQU 400
PTS_SHELL_KILL  EQU 500
PTS_MUSHROOM    EQU 1000
PTS_BRICK       EQU 50
PTS_PER_SECOND  EQU 50
STOMP_MAX       EQU 10

; ---- timings ----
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

; ---- game states ----
STATE_TITLE     EQU 0
STATE_PLAYING   EQU 1
STATE_PAUSED    EQU 2
STATE_DYING     EQU 3
STATE_LIFELOST  EQU 4
STATE_WIN       EQU 5
STATE_LEVELDONE EQU 6
STATE_GAMEOVER  EQU 7
STATE_EXIT      EQU 8

; ---- enemy types ----
ENEMY_NONE      EQU 0
ENEMY_GOOMBA    EQU 1
ENEMY_KOOPA     EQU 2
ENEMY_SHELL     EQU 3

; ---- enemy states ----
ENS_WAIT        EQU 0
ENS_WALK        EQU 1
ENS_FLAT        EQU 2
ENS_SHELL_STILL EQU 3
ENS_SHELL_SLIDE EQU 4

; ---- enemy record layout ----
EN_TYPE         EQU 0
EN_STATE        EQU 1
EN_X            EQU 2
EN_Y            EQU 4
EN_SPEED        EQU 6
EN_DIR          EQU 8
EN_TIMER        EQU 9
EN_VY           EQU 10
EN_SIZE         EQU 12

; ============================================================
; ===== VARIABLES =====
; ============================================================

; ---- hero (Mario) ----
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

; ---- camera & fast-redraw state ----
camera_x        dw 0
prev_camera_x   dw 0
need_redraw     db 1
prev_mario_x    dw START_X
prev_mario_y    dw START_Y

; ---- score and status ----
score_lo        dw 0
score_hi        dw 0
coins           db 0
lives           db START_LIVES

; ---- clock ----
time_left       dw LEVEL_TIME
tick_count      dw 0
last_tick       dw 0
sec_ticks       db 0

; ---- keys ----
key_state       times 128 db 0
key_extended    db 0

; ---- saved interrupt vectors ----
old_int09       dd 0
old_int08       dd 0

; ---- game control ----
game_state      db STATE_TITLE
fb_seg          dw 0
menu_choice     db 0
win_timer       dw 0
death_timer     dw 0

; ---- enemies ----
enemies         times MAX_ENEMIES*EN_SIZE db 0

; ---- score tables ----
stomp_points    dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000
flag_points     dw 5000, 2000, 800, 400, 100
flag_zone       db 0,0,0,0,1,2,3,3,4,4,4,4

; Module 2: Video Mode and Colours
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; SetVideoMode: switches screen to 320x200 256-color Mode 13h
; ------------------------------------------------------------
SetVideoMode:
    push ax
    mov ax, 0013h
    int 10h
    pop ax
    ret

; ------------------------------------------------------------
; SetTextMode: restores standard 80x25 text mode (03h) on exit
; ------------------------------------------------------------
SetTextMode:
    push ax
    mov ax, 0003h
    int 10h
    pop ax
    ret

; ------------------------------------------------------------
; PutPixel: draws a single pixel into [fb_seg]
; Stack args: [bp+8]=x, [bp+6]=y, [bp+4]=color, ret 6
; ------------------------------------------------------------
PutPixel:
    push bp
    mov bp, sp
    push ax
    push bx
    push dx
    push di
    push es

    mov bx, [bp + 8]            ; x
    mov dx, [bp + 6]            ; y
    mov al, [bp + 4]            ; color

    cmp bx, 0
    jl .pp_done
    cmp bx, SCREEN_W
    jge .pp_done
    cmp dx, 0
    jl .pp_done
    cmp dx, SCREEN_H
    jge .pp_done

    ; offset = y * 320 + x = (y * 256) + (y * 64) + x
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

; ------------------------------------------------------------
; FillRect: draws a filled rectangle into [fb_seg]
; Stack args:
;   [bp+12] = x
;   [bp+10] = y
;   [bp+8]  = width
;   [bp+6]  = height
;   [bp+4]  = color
;   ret 10
; ------------------------------------------------------------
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

    mov bx, [bp + 12]           ; x
    mov dx, [bp + 10]           ; y
    mov si, [bp + 8]            ; width
    mov cx, [bp + 6]            ; height
    mov al, [bp + 4]            ; color

    ; Clip top/bottom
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
    ; Clip left/right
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
    ; Compute starting offset = y * 320 + x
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

; Module 3: Level Map and Tile Drawing
; Reorganized from the supplied Mario source.


map_original:
    ; Row 0: HUD strip (y = 0..15)
    times 60 db TILE_SKY
    ; Row 1: Sky (y = 16..31)
    times 60 db TILE_SKY
    ; Row 2: Flagpole top (y = 32..47)
    times 55 db 0
    db 12,0,0,0,0
    ; Row 3: Floating coins & blocks (y = 48..63)
    db 0,0,0,0,0,0,0,0,0,0,0,0,11,11,11,0,0,0,0,0
    db 0,0,0,0,0,0,2,2,3,2,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,12,0,0,0,0
    ; Row 4: Flagpole shaft (y = 64..79)
    times 55 db 0
    db 12,0,0,0,0
    ; Row 5: Stair top & flagpole (y = 80..95)
    times 52 db 0
    db 10,0,0,12,0,0,0,0
    ; Row 6: '?' blocks, bricks, coins, stairs, flagpole (y = 96..111)
    db 0,0,0,0,0,0,3,0,0,2,4,2,3,2,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,11,11,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,0,10,10,0,0,12,0,0,0,0
    ; Row 7: Tall pipe top, stairs, flagpole (y = 112..127)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,6,7,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    db 0,0,0,0,0,0,0,0,0,0,10,10,10,0,0,12,0,0,0,0
    ; Row 8: Short pipe top, pipes, stairs, flagpole (y = 128..143)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6,7,0,0
    db 0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,0,0,6,7
    db 0,0,0,0,0,0,0,0,0,10,10,10,10,0,0,12,0,0,0,0
    ; Row 9: Pipe bases, stairs, flagpole base (y = 144..159)
    db 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,9,0,0
    db 0,0,8,9,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8,9
    db 0,0,0,0,0,0,0,0,10,10,10,10,10,0,0,10,0,0,0,0
    ; Row 10: Ground top layer with 2 pits (y = 160..175)
    times 26 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 16 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 14 db TILE_GROUND
    ; Row 11: Ground bottom layer (y = 176..191)
    times 26 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 16 db TILE_GROUND
    db TILE_SKY, TILE_SKY
    times 14 db TILE_GROUND

map_working:
    times MAP_COLS * MAP_ROWS db 0

; ------------------------------------------------------------
; ResetMap: copies clean map_original into map_working
; ------------------------------------------------------------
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
    mov cx, MAP_COLS * MAP_ROWS
    cld
    rep movsb

    pop es
    pop di
    pop si
    pop cx
    pop ax
    ret

; ------------------------------------------------------------
; IsSolidTile: CF = 1 if AL is solid (1..10), CF = 0 if passable
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; DrawBox: draws a solid rectangle (BX=x, DX=y, CX=w, SI=h, AL=color)
; ------------------------------------------------------------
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

; ------------------------------------------------------------
; DrawOutlinedBox: draws a 16x16 block with a 1px black border
;                  and inner fill colour in AL
; ------------------------------------------------------------
DrawOutlinedBox:
    push ax
    push bx
    push cx
    push dx
    push si

    ; 16x16 black outline
    push ax
    mov cx, 16
    mov si, 16
    mov al, 0
    call DrawBox
    pop ax

    ; 14x14 inner color fill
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
    dw DrawTile.t_sky           ; 0 = sky
    dw DrawTile.t_ground        ; 1 = ground
    dw DrawTile.t_brick         ; 2 = brick
    dw DrawTile.t_qblock        ; 3 = ? coin
    dw DrawTile.t_qblock        ; 4 = ? mushroom
    dw DrawTile.t_empty         ; 5 = used ? block
    dw DrawTile.t_pipe_top      ; 6 = pipe top-left
    dw DrawTile.t_pipe_top      ; 7 = pipe top-right
    dw DrawTile.t_pipe_body     ; 8 = pipe body-left
    dw DrawTile.t_pipe_body     ; 9 = pipe body-right
    dw DrawTile.t_stair         ; 10 = stair block
    dw DrawTile.t_coin          ; 11 = coin
    dw DrawTile.t_flag          ; 12 = flagpole

; ------------------------------------------------------------
; DrawTile: draws a clean, outlined 16x16 tile at (BX, DX)
; ------------------------------------------------------------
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
    jmp [tile_draw_table + si]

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

; ------------------------------------------------------------
; RenderLevel: draws visible map rows 1..11 into [fb_seg]
; ------------------------------------------------------------
RenderLevel:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    ; Bottom 8px black border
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
    mov cx, VISIBLE_COLS + 1

.col_loop:
    mov al, [map_working + si]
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

; Module 4: Sprites
; Reorganized from the supplied Mario source.

;  4  = Red (Mario cap & shirt)
;  6  = Brown (Mario hair, boots, Goomba cap, Koopa shell trim)
;  14 = Yellow (Overall buttons, Koopa skin/beak, Mushroom spots)
;  15 = White (Gloves, eyes, Mushroom spots/stem)
;  43 = Peach / Skin tone (Mario face & hands)
;  1  = Blue (Mario overalls)
;  2  = Green (Koopa shell)
;  8  = Dark Grey / Black outline (eyes & shoes)
; =============================================================================

; ------------------------------------------------------------
; Name     : DrawSprite16
; Purpose  : draws a 16x16 bitmap sprite at screen (BX, DX) with transparency
;            and optional horizontal mirroring (flip = 0 right, 1 left)
; Inputs   : SI = pointer to 256-byte (16x16) sprite bitmap
;            BX = screen left X (signed), DX = screen top Y (signed)
;            AL = flip flag (0 = normal right-facing, 1 = mirrored left-facing)
; Outputs  : draws non-zero pixels via PutPixel (clips automatically)
; Changes  : none (all registers saved and restored)
; ------------------------------------------------------------
DrawSprite16:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    ; Quick horizontal culling if completely off-screen
    cmp bx, -16
    jle near .ds_done
    cmp bx, SCREEN_W
    jge near .ds_done

    mov [ds_flip], al           ; save flip flag (0 or 1)
    mov [ds_base_x], bx         ; save starting left X
    mov [ds_curr_y], dx         ; save current Y

    mov cx, 16                  ; 16 rows tall
.row_loop:
    push cx                     ; save outer row counter

    mov bx, [ds_base_x]         ; reset screen X to left edge of sprite
    xor di, di                  ; DI = column index (0..15)

.col_loop:
    push bx                     ; temporarily save screen X
    mov bx, si                  ; BX = base pointer to current sprite row

    cmp byte [ds_flip], 0
    je .no_flip
    mov ax, 15
    sub ax, di                  ; AX = 15 - DI (mirrored column)
    add bx, ax
    mov al, [bx]                ; read mirrored pixel colour
    jmp .got_pixel

.no_flip:
    mov al, [bx + di]           ; read normal pixel colour

.got_pixel:
    pop bx                      ; restore screen X

    cmp al, 0                   ; 0 = transparent pixel -> skip
    je .next_col

    ; Call stack-based PutPixel(x = BX, y = [ds_curr_y], colour = AL)
    xor ah, ah
    push bx                     ; [bp+8] = x
    push word [ds_curr_y]       ; [bp+6] = y
    push ax                     ; [bp+4] = colour
    call PutPixel               ; PutPixel clips x>=320 / y>=200 and cleans stack

.next_col:
    inc bx                      ; advance screen X by 1 pixel
    inc di                      ; advance sprite column (0..15)
    cmp di, 16
    jb .col_loop

    add si, 16                  ; advance bitmap pointer to next row (16 bytes)
    inc word [ds_curr_y]        ; advance screen Y by 1 pixel
    pop cx                      ; restore outer row counter
    loop .row_loop

.ds_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

ds_flip         db 0
ds_base_x       dw 0
ds_curr_y       dw 0

; =============================================================================
; 16x16 BITMAP DATA TABLES (256 bytes each)
; =============================================================================

; --- SMALL MARIO: STANDING (pose = 0) ---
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

; --- SMALL MARIO: RUNNING STRIDE (pose = 1) ---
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

; --- SMALL MARIO: JUMPING (pose = 2) ---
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

; --- SUPER MARIO TOP HALF (16x16 upper head & chest) ---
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

; --- SUPER MARIO BOTTOM HALF: STANDING (16x16 legs & boots) ---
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

; --- SUPER MARIO BOTTOM HALF: RUNNING (16x16 legs & boots) ---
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

; --- GOOMBA: WALKING (16x16) ---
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

; --- GOOMBA: SQUASHED FLAT (16x16) ---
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

; --- KOOPA TROOPA: WALKING (16x16, faces right by default) ---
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

; --- KOOPA SHELL (16x16) ---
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

; --- SUPER MUSHROOM POWER-UP (16x16) ---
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

; ------------------------------------------------------------
; Name     : DrawMario
; Purpose  : draws Mario at his current position (mario_x, mario_y)
;            using form (0=Small, 1=Super), pose (0=stand, 1=run, 2=jump),
;            facing (0=right, 1=left), and invuln_timer blinking
; Inputs   : global variables mario_x, mario_y, form, pose, facing, invuln_timer, camera_x
; Outputs  : draws Small (16x16) or Super (16x32) Mario into [fb_seg]
; Changes  : none (all registers saved and restored)
; ------------------------------------------------------------
DrawMario:
    push ax
    push bx
    push dx
    push si

    ; If invuln_timer > 0, blink every 4 frames
    mov ax, [invuln_timer]
    cmp ax, 0
    je .calc_screen_pos
    test ax, 0004h
    jnz .dm_done

.calc_screen_pos:
    mov bx, [mario_x]
    sub bx, [camera_x]          ; screen X

    mov dx, [mario_y]
    shr dx, 8                   ; whole world feet Y

    mov al, [facing]            ; 0 = right, 1 = left

    cmp byte [form], 0
    jne .draw_super

    ; --- SMALL MARIO (16x16) ---
    sub dx, SMALL_H             ; top Y = feet Y - 16
    mov si, spr_mario_small_stand
    cmp byte [pose], 1
    jne .chk_small_jump
    mov si, spr_mario_small_run
    jmp .render_small
.chk_small_jump:
    cmp byte [pose], 2
    jne .render_small
    mov si, spr_mario_small_jump
.render_small:
    call DrawSprite16
    jmp .dm_done

.draw_super:
    ; --- SUPER MARIO (16x32 = upper 16x16 + lower 16x16) ---
    sub dx, SUPER_H             ; top Y = feet Y - 32
    mov si, spr_super_top
    call DrawSprite16

    add dx, TILE_SIZE           ; lower 16x16 legs
    mov si, spr_super_bot_stand
    cmp byte [pose], 0
    je .render_super_bot
    mov si, spr_super_bot_run
.render_super_bot:
    call DrawSprite16

.dm_done:
    pop si
    pop dx
    pop bx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : DrawEnemies
; Purpose  : loops through all 8 enemy slots and draws active ones
; Inputs   : global enemies table (MAX_ENEMIES x EN_SIZE) and camera_x
; Outputs  : draws Goombas, Koopas, and Shells into [fb_seg]
; Changes  : none (all registers saved and restored)
; ------------------------------------------------------------
DrawEnemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov di, enemies             ; DI points to enemy record 0
    mov cx, MAX_ENEMIES         ; 8 slots

.enemy_loop:
    mov al, [di + EN_TYPE]
    cmp al, ENEMY_NONE          ; empty slot?
    je near .next_enemy

    ; Calculate screen X = EN_X - camera_x (whole pixels)
    mov bx, [di + EN_X]
    sub bx, [camera_x]

    ; Calculate screen top Y = EN_Y - 16 (whole pixels)
    mov dx, [di + EN_Y]
    sub dx, TILE_SIZE

    cmp al, ENEMY_GOOMBA
    je .draw_goomba
    cmp al, ENEMY_KOOPA
    je .draw_koopa
    cmp al, ENEMY_SHELL
    je .draw_shell
    jmp .next_enemy

.draw_goomba:
    mov si, spr_goomba_walk
    cmp byte [di + EN_STATE], ENS_FLAT
    jne .render_goomba
    mov si, spr_goomba_flat
.render_goomba:
    xor al, al                  ; Goomba doesn't need horizontal flip
    call DrawSprite16
    jmp .next_enemy

.draw_koopa:
    mov si, spr_koopa_walk
    mov al, [di + EN_DIR]       ; 0 = facing right, 1 = facing left (mirrored)
    call DrawSprite16
    jmp .next_enemy

.draw_shell:
    mov si, spr_koopa_shell
    xor al, al
    call DrawSprite16

.next_enemy:
    add di, EN_SIZE             ; advance 12 bytes to next enemy record
    loop .enemy_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Module 5: Frame Buffer and Block Operations
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; FlipBackBuffer: copies game area (rows 16..191) from [fb_seg]
;                 to VGA screen (0A000h) in one burst
; ------------------------------------------------------------
FlipBackBuffer:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax, VIDEO_SEG
    mov es, ax
    mov ax, [fb_seg]
    mov ds, ax

    mov si, HUD_HEIGHT * SCREEN_W       ; row 16 (offset 5120)
    mov di, si
    mov cx, (VISIBLE_H - HUD_HEIGHT) * SCREEN_W / 2 ; 176 * 160 words
    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

; ------------------------------------------------------------
; FlipFullBuffer: copies entire 320x200 screen (including HUD)
;                 from [fb_seg] to VGA screen (0A000h)
; ------------------------------------------------------------
FlipFullBuffer:
    push ax
    push cx
    push si
    push di
    push ds
    push es

    mov ax, VIDEO_SEG
    mov es, ax
    mov ax, [fb_seg]
    mov ds, ax

    xor si, si
    xor di, di
    mov cx, SCREEN_W * SCREEN_H / 2     ; 32,000 words (64,000 bytes)
    cld
    rep movsw

    pop es
    pop ds
    pop di
    pop si
    pop cx
    pop ax
    ret

; Module 6: Camera and Scrolling
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; ScrollScreenLeft: shifts [fb_seg] rows 16..191 left by CX pixels
;                   and draws only the newly revealed right strip
; Inputs : CX = pixels scrolled right (1..4), [camera_x] = new camera X
; ------------------------------------------------------------
ScrollScreenLeft:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push ds
    push es

    ; 1. Fast RAM shift of rows 16..191 (176 scanlines) left by CX pixels in [fb_seg]
    mov ax, [fb_seg]
    mov ds, ax
    mov es, ax

    mov di, HUD_HEIGHT * SCREEN_W       ; start at row 16, col 0
    mov bx, VISIBLE_H - HUD_HEIGHT      ; 176 rows to shift
.shift_row:
    mov si, di
    add si, cx                          ; source = dest + scroll_delta
    push cx
    mov dx, SCREEN_W
    sub dx, cx                          ; bytes to copy = 320 - scroll_delta
    mov cx, dx
    cld
    rep movsb
    pop cx
    add di, cx
    dec bx
    jnz .shift_row

    pop es
    pop ds

    ; 2. Redraw only the 2 rightmost visible tile columns (cols 19 & 20)
    mov ax, [camera_x]
    mov cx, ax
    shr cx, 4
    and ax, 0Fh
    neg ax

    add cx, VISIBLE_COLS - 1
    add ax, (VISIBLE_COLS - 1) * TILE_SIZE
    mov [rl_start_x], ax
    mov [rl_start_col], cx

    mov di, 1
.edge_row_loop:
    cmp di, MAP_ROWS
    jge .ssl_done

    mov si, di
    shl si, 6
    mov ax, di
    shl ax, 2
    sub si, ax
    add si, [rl_start_col]

    mov dx, di
    shl dx, 4
    mov bx, [rl_start_x]

    mov al, [map_working + si]
    call DrawTile
    inc si
    add bx, TILE_SIZE
    mov al, [map_working + si]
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

; Module 7: Keyboard Interrupt Handler
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; Name     : InstallHandlers
; Purpose  : saves original BIOS INT 09h (keyboard) and INT 08h (timer)
;            interrupt vectors and installs our custom real-time handlers
; Inputs   : none
; Outputs  : updates [old_int09], [old_int08], and IVT entries 08h & 09h
; Changes  : none (AX, BX, DX, ES are saved and restored)
; ------------------------------------------------------------
InstallHandlers:
    push ax
    push bx
    push dx
    push es

    ; 1. Save original INT 09h (Keyboard) vector using DOS function 35h
    mov ax, 3509h
    int 21h                     ; returns ES:BX = current INT 09h handler
    mov [old_int09], bx
    mov [old_int09 + 2], es

    ; 2. Save original INT 08h (System Timer) vector using DOS function 35h
    mov ax, 3508h
    int 21h                     ; returns ES:BX = current INT 08h handler
    mov [old_int08], bx
    mov [old_int08 + 2], es

    ; 3. Clear key_state table (all 128 keys = 0 / released)
    call ClearKeys

    ; 4. Install custom INT 09h and INT 08h handlers safely with interrupts off
    cli
    mov ax, 2509h               ; DOS function 25h = set interrupt vector 09h
    mov dx, KeyboardISR
    int 21h

    mov ax, 2508h               ; DOS function 25h = set interrupt vector 08h
    mov dx, TimerISR
    int 21h
    sti

    pop es
    pop dx
    pop bx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : ClearKeys
; Purpose  : resets all 128 bytes of key_state to 0 (no keys held)
; Inputs   : none
; Outputs  : zeroes key_state[0..127] and key_extended
; Changes  : none (AX, CX, DI, ES are saved and restored)
; ------------------------------------------------------------
ClearKeys:
    push ax
    push cx
    push di
    push es

    push ds
    pop es
    mov di, key_state
    mov cx, 128
    xor al, al
    cld
    rep stosb
    mov byte [key_extended], 0

    pop es
    pop di
    pop cx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : IsKeyDown
; Purpose  : checks if a specific scan code is currently held down
; Inputs   : AL = scan code (0..127, e.g., SC_LEFT, SC_SPACE, SC_ESC)
; Outputs  : Zero Flag (ZF) = 0 (JNZ) if held down, ZF = 1 (JZ) if released
; Changes  : Flags only (all registers preserved)
; ------------------------------------------------------------
IsKeyDown:
    push bx
    xor bh, bh
    mov bl, al
    and bl, 7Fh                 ; keep within 0..127 bounds
    cmp byte [key_state + bx], 0
    pop bx
    ret

; ------------------------------------------------------------
; Name     : KeyboardISR
; Purpose  : hardware interrupt 09h handler; updates key_state[0..127]
;            with 1 on key press (make) and 0 on key release (break)
; Inputs   : hardware port 60h (keyboard scan code)
; Outputs  : updates key_state array and sends EOI (20h) to PIC port 20h
; Changes  : none (interrupt handler saves/restores all used registers)
; ------------------------------------------------------------
KeyboardISR:
    push ax
    push bx
    push ds

    push cs
    pop ds                      ; ensure DS points to our .COM data segment

    in al, 60h                  ; read raw scan code from keyboard controller

    cmp al, 0E0h                ; extended key prefix (sent before arrow keys)?
    jne .not_e0
    mov byte [key_extended], 1
    jmp .eoi

.not_e0:
    mov byte [key_extended], 0  ; clear extended flag (arrow scan codes 4Bh/4Dh/48h/50h are unique < 128)

    test al, 80h                ; bit 7 set = key released (break code)?
    jnz .key_released

    ; --- KEY PRESSED (Make code: bit 7 == 0) ---
    xor bh, bh
    mov bl, al
    and bl, 7Fh
    mov byte [key_state + bx], 1
    jmp .eoi

.key_released:
    ; --- KEY RELEASED (Break code: bit 7 == 1) ---
    xor bh, bh
    mov bl, al
    and bl, 7Fh                 ; strip release bit 7 to get base scan code
    mov byte [key_state + bx], 0

.eoi:
    ; Acknowledge keyboard controller (toggle bit 7 of port 61h)
    in al, 61h
    mov ah, al
    or al, 80h
    out 61h, al
    mov al, ah
    out 61h, al

    ; Send End-of-Interrupt (EOI) to Programmable Interrupt Controller (PIC)
    mov al, 20h
    out 20h, al

    pop ds
    pop bx
    pop ax
    iret

; Module 8: Timer and Game Clock
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; Name     : TimerISR
; Purpose  : hardware interrupt 08h handler; increments tick_count every
;            timer tick and chains to original BIOS INT 08h for system clock
; Inputs   : hardware IRQ 0 timer pulse
; Outputs  : increments [tick_count]
; Changes  : none (chains to [old_int08], which executes IRET)
; ------------------------------------------------------------
TimerISR:
    push ds
    push cs
    pop ds                      ; ensure DS points to our .COM segment

    inc word [tick_count]       ; advance frame/tick counter

    pop ds
    jmp far [cs:old_int08]      ; chain to original BIOS timer handler (sends EOI & IRET)

; ------------------------------------------------------------
; Name     : WaitNextFrame
; Purpose  : paces the game loop to 1 frame per timer tick and updates
;            the level countdown clock (time_left) once every TICKS_PER_SEC
; Inputs   : [tick_count], [last_tick], [sec_ticks], [time_left]
; Outputs  : updates [last_tick], [sec_ticks], and decrements [time_left]
; Changes  : none (AX is saved and restored)
; ------------------------------------------------------------
WaitNextFrame:
    push ax

.spin:
    hlt

    mov ax, [tick_count]
    cmp ax, [last_tick]
    je .spin

    mov [last_tick], ax

    pop ax
    ret
; Early dependency from Module 15: restore interrupt vectors
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; Name     : RestoreHandlers
; Purpose  : puts back the original BIOS INT 09h and INT 08h vectors
;            MUST be called before exiting to DOS so the keyboard/clock work
; Inputs   : [old_int09], [old_int08]
; Outputs  : restores original IVT entries 08h & 09h
; Changes  : none (AX, DX, DS are saved and restored)
; ------------------------------------------------------------
RestoreHandlers:
    push ax
    push dx
    push ds

    cli
    ; Restore original INT 09h vector
    mov dx, [cs:old_int09]
    mov ds, [cs:old_int09 + 2]
    mov ax, 2509h
    int 21h

    ; Restore original INT 08h vector
    mov dx, [cs:old_int08]
    mov ds, [cs:old_int08 + 2]
    mov ax, 2508h
    int 21h
    sti

    pop ds
    pop dx
    pop ax
    ret



; Module 9: Player Movement and Physics
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; Name     : InitMario
; Purpose  : places Mario at the start of the level with zero
;            speed, Small Mario size, and camera at x = 0
; Inputs   : none
; Outputs  : sets mario_x, mario_y, velocities, form, hp,
;            pose, camera_x, need_redraw, and STATE_PLAYING
; Changes  : none
; ------------------------------------------------------------
InitMario:
    mov word [mario_x], START_X       ; starting X = 32 whole pixels
    mov byte [mario_x_sub], 0         ; clear fractional subpixel counter
    mov word [mario_y], START_Y * 256 ; feet start at Y = 160 (in 8.8 fixed point)
    mov word [mario_vx], 0            ; not moving sideways yet
    mov word [mario_vy], 0            ; not moving up or down yet
    mov byte [facing], 0              ; 0 = facing right
    mov byte [on_ground], 1           ; 1 = standing on solid ground
    mov byte [form], 0                ; 0 = Small Mario (16 pixels tall)
    mov byte [hp], 1                  ; 1 hit point when small
    mov word [invuln_timer], 0        ; no blinking safety frames active
    mov byte [stomp_chain], 0         ; reset consecutive stomp combo
    mov byte [pose], 0                ; 0 = standing pose
    mov word [camera_x], 0            ; camera starts at far-left edge (0)
    mov byte [need_redraw], 1         ; force full background draw on next frame
    mov byte [game_state], STATE_PLAYING ; begin active gameplay
    ret

; ------------------------------------------------------------
; Name     : UpdateMarioPhysics
; Purpose  : runs once per frame to move Mario sideways with
;            acceleration and friction, handle jumping and
;            gravity, stop Mario at walls/floors/ceilings,
;            bump ?-blocks/bricks, and scroll the camera
; Inputs   : mario_x, mario_y, mario_vx, mario_vy, on_ground,
;            facing, form, pose, key_state, camera_x, map_working
; Outputs  : updates Mario's coordinates, speeds, pose, camera_x,
;            need_redraw, and modified blocks in map_working
; Changes  : none (all registers saved and restored)
; ------------------------------------------------------------
UpdateMarioPhysics:
    push ax                         ; save registers we will use
    push bx
    push cx
    push dx
    push si

    ; Only move Mario while the game is actively playing
    cmp byte [game_state], STATE_PLAYING
    jne near .ump_done

    ; =========================================================================
    ; 1. SIDEWAYS MOVEMENT: ACCELERATION, SPRINT (LSHIFT) & FRICTION
    ; =========================================================================
    ; Check if Left Shift is held to pick Mario's top sideways speed
    mov cx, MAX_WALK                ; default top speed = 1.5 pixels/frame
    mov al, SC_LSHIFT
    call IsKeyDown                  ; ZF = 0 (JNZ) if held, ZF = 1 (JZ) if not
    jz .check_horiz_keys            ; not held -> keep normal walking speed
    mov cx, MAX_RUN                 ; held -> boost top speed to 2.5 pixels/frame

.check_horiz_keys:
    ; Check if Left Arrow key is held down
    mov al, SC_LEFT
    call IsKeyDown
    jz .check_right_key             ; Left not pressed -> check Right Arrow instead

    ; Left Arrow is held: turn left and speed up toward -max_speed
    mov byte [facing], 1            ; 1 = face left
    mov ax, [mario_vx]              ; get current sideways speed
    sub ax, WALK_ACCEL              ; push speed further left (more negative)
    neg cx                          ; flip max speed negative (-MAX_WALK or -MAX_RUN)
    cmp ax, cx                      ; did we exceed the left speed limit?
    jge .store_vx_move              ; no -> keep new speed
    mov ax, cx                      ; yes -> cap at -max_speed
    jmp .store_vx_move

.check_right_key:
    ; Check if Right Arrow key is held down
    mov al, SC_RIGHT
    call IsKeyDown
    jz .apply_friction              ; neither Left nor Right held -> slow down with friction

    ; Right Arrow is held: turn right and speed up toward +max_speed
    mov byte [facing], 0            ; 0 = face right
    mov ax, [mario_vx]              ; get current sideways speed
    add ax, WALK_ACCEL              ; push speed further right (more positive)
    cmp ax, cx                      ; did we exceed the right speed limit?
    jle .store_vx_move              ; no -> keep new speed
    mov ax, cx                      ; yes -> cap at +max_speed
    jmp .store_vx_move

.apply_friction:
    ; Neither arrow key is held, so gradually bring sideways speed back to 0
    mov ax, [mario_vx]
    cmp ax, 0
    je .store_vx_move               ; already stopped -> nothing to slow down
    jg .fric_pos                    ; moving right -> subtract friction

    ; Moving left (negative speed): add friction until we reach 0
    add ax, FRICTION
    cmp ax, 0
    jle .store_vx_move              ; still moving left -> keep slowed speed
    xor ax, ax                      ; crossed 0 -> come to a full stop
    jmp .store_vx_move

.fric_pos:
    ; Moving right (positive speed): subtract friction until we reach 0
    sub ax, FRICTION
    cmp ax, 0
    jge .store_vx_move              ; still moving right -> keep slowed speed
    xor ax, ax                      ; crossed 0 -> come to a full stop

.store_vx_move:
    mov [mario_vx], ax              ; save updated sideways speed
    cmp ax, 0
    je near .update_idle_pose       ; if speed is 0, skip movement and show standing pose

    ; Add signed 8.8 velocity AX to 24-bit position (mario_x : mario_x_sub)
    cwd
    add [mario_x_sub], al           ; add fractional byte
    adc [mario_x], ah               ; add signed whole-pixel byte + carry/borrow
    adc byte [mario_x + 1], dl      ; apply sign extension for negative speeds

    ; Stop Mario from walking backward past the left edge of the camera view
    mov ax, [mario_x]
    cmp ax, [camera_x]
    jge .check_right_edge           ; still inside screen -> check right boundary
    mov ax, [camera_x]              ; clamp Mario to left edge of camera
    mov [mario_x], ax
    mov word [mario_vx], 0          ; stop sideways momentum at edge
    jmp .check_x_collisions

.check_right_edge:
    ; Stop Mario from walking past the right end of the 960-pixel level
    mov ax, [mario_x]
    cmp ax, LEVEL_W_PX - TILE_SIZE  ; rightmost allowed X = 944
    jle .check_x_collisions         ; inside level -> check wall collisions
    mov word [mario_x], LEVEL_W_PX - TILE_SIZE ; clamp at end of level
    mov word [mario_vx], 0          ; stop sideways speed

    ; =========================================================================
    ; 2. SIDEWAYS WALL COLLISION (STOP MARIO FROM WALKING INTO BLOCKS/PIPES)
    ; =========================================================================
.check_x_collisions:
    ; Pick the front edge of Mario's 12px hitbox based on which way he's moving
    mov bx, [mario_x]               ; whole-pixel X
    add bx, 2                       ; left edge of hitbox (2px inside 16px sprite)
    cmp word [mario_vx], 0
    jl .x_edge_ready                ; moving left -> test left hitbox edge
    add bx, HIT_W - 1               ; moving right -> test right hitbox edge (X + 13)

.x_edge_ready:
    ; Find Y coordinates of Mario's feet and head so we can test both against walls
    mov dx, [mario_y]
    shr dx, 8                       ; feet Y in whole pixels
    dec dx                          ; lift 1px up so flat floor tiles don't trigger wall hit

    mov si, dx                      ; SI will hold Mario's head Y
    sub si, SMALL_H - 2             ; head Y for Small Mario (14px above feet)
    cmp byte [form], 0
    je .test_wall_tiles             ; Small Mario -> head Y is ready
    sub si, TILE_SIZE               ; Super Mario is 16px taller -> raise head Y

.test_wall_tiles:
    ; Test 1: Check foot level against solid walls
    call CheckPixelSolid
    jc .hit_wall_x                  ; CF = 1 -> hit a wall at foot level

    ; Test 2: Check head level against solid walls
    push dx
    mov dx, si                      ; temporarily put head Y into DX
    call CheckPixelSolid
    pop dx                          ; restore feet Y into DX
    jc .hit_wall_x                  ; CF = 1 -> hit a wall at head level

    ; Test 3: If Super Mario (32px tall), also check middle/waist height
    cmp byte [form], 0
    je .set_run_pose                ; Small Mario only needs 2 checks
    push dx
    sub dx, TILE_SIZE               ; waist Y = 16px above feet
    call CheckPixelSolid
    pop dx
    jnc .set_run_pose               ; no wall hit -> update running animation

.hit_wall_x:
    ; Mario bumped into a wall sideways: snap him flush against the tile's edge
    cmp word [mario_vx], 0
    jg .snap_left_wall              ; moving right -> snap to left face of tile

    ; Moving left: snap Mario to the right edge of the solid tile
    and bx, 0FFF0h                  ; round X down to tile's left edge (multiple of 16)
    add bx, TILE_SIZE - 2           ; tile's right edge minus 2px hitbox margin
    mov [mario_x], bx
    mov word [mario_vx], 0          ; stop sideways speed
    jmp .set_run_pose

.snap_left_wall:
    ; Moving right: snap Mario to the left edge of the solid tile
    and bx, 0FFF0h                  ; round X down to tile's left edge
    sub bx, 2 + HIT_W               ; place Mario's right hitbox edge flush with tile
    mov [mario_x], bx
    mov word [mario_vx], 0          ; stop sideways speed

.set_run_pose:
    ; Alternate between standing (0) and running (1) poses every 4 ticks on ground
    cmp byte [on_ground], 1
    jne .vertical_physics           ; in midair -> keep jump pose
    mov ax, [tick_count]
    test ax, 0004h                  ; toggle pose every 4 timer ticks
    jz .run_frame_1
    mov byte [pose], 0              ; stride frame A
    jmp .vertical_physics
.run_frame_1:
    mov byte [pose], 1              ; stride frame B
    jmp .vertical_physics

.update_idle_pose:
    ; Mario has 0 sideways speed: show standing pose if he is on the ground
    cmp byte [on_ground], 1
    jne .vertical_physics
    mov byte [pose], 0              ; standing pose

    ; =========================================================================
    ; 3. JUMPING, VARIABLE JUMP HEIGHT & GRAVITY
    ; =========================================================================
.vertical_physics:
    ; Check if Spacebar (Jump) is held down
    mov al, SC_SPACE
    call IsKeyDown
    jz .space_not_held              ; Space not held -> check early jump release

    ; Space is held: launch a jump only if Mario is standing on solid ground
    cmp byte [on_ground], 1
    jne .apply_gravity              ; already in air -> prevent double-jumping
    mov word [mario_vy], JUMP_START ; give strong upward velocity (-5.5 px/frame)
    mov byte [on_ground], 0         ; mark Mario as airborne
    mov byte [pose], 2              ; switch to jumping pose
    push si
    mov si, sfx_jump
    call PlaySound
    pop si
    jmp .apply_gravity

.space_not_held:
    ; Variable jump height: if Space is released early while rising fast,
    ; cut upward speed to JUMP_CUTOFF (-2.0) so tapping Space gives a short hop
    cmp byte [on_ground], 0
    jne .apply_gravity              ; on ground -> nothing to cut
    mov ax, [mario_vy]
    cmp ax, JUMP_CUTOFF             ; rising faster than -2.0 px/frame?
    jge .apply_gravity              ; no -> let gravity slow him naturally
    mov word [mario_vy], JUMP_CUTOFF ; yes -> cap upward speed

.apply_gravity:
    ; Pull Mario downward each frame by adding GRAVITY to vertical speed
    mov ax, [mario_vy]
    add ax, GRAVITY                 ; accelerate downward
    cmp ax, MAX_FALL                ; reached terminal fall speed (4.0 px/frame)?
    jle .store_vy
    mov ax, MAX_FALL                ; cap fall speed so Mario never skips through tiles
.store_vy:
    mov [mario_vy], ax
    add [mario_y], ax               ; move Mario vertically (8.8 fixed point)

    ; Check if Mario fell down a pit below the bottom of the screen (Y >= 192)
    mov dx, [mario_y]
    shr dx, 8                       ; convert feet Y to whole pixels
    cmp dx, PIT_Y
    jl .check_y_collisions          ; still above pit -> check floor/ceiling collisions
    call KillMario                  ; fell into a pit -> lose a life
    jmp .ump_done

    ; =========================================================================
    ; 4. VERTICAL COLLISIONS (FLOOR LANDING & CEILING BLOCK HITS)
    ; =========================================================================
.check_y_collisions:
    mov ax, [mario_vy]
    cmp ax, 0
    jl .check_ceiling               ; negative speed = moving upward -> check head hit

    ; --- MOVING DOWNWARD (OR STANDING): CHECK SOLID FLOOR UNDER BOTH FEET ---
    mov dx, [mario_y]
    shr dx, 8                       ; feet Y in whole pixels

    ; Check tile under Mario's left foot
    mov bx, [mario_x]
    add bx, 2                       ; left edge of hitbox
    call CheckPixelSolid
    jc .land_on_floor               ; solid tile under left foot -> land

    ; Check tile under Mario's right foot
    add bx, HIT_W - 1               ; right edge of hitbox
    call CheckPixelSolid
    jc .land_on_floor               ; solid tile under right foot -> land

    ; Empty air under both feet -> Mario is falling
    mov byte [on_ground], 0
    mov byte [pose], 2              ; airborne jump/fall pose
    jmp .update_camera

.land_on_floor:
    ; Snap Mario's feet cleanly onto the top surface of the floor tile
    and dx, 0FFF0h                  ; round Y down to top of tile (multiple of 16)
    shl dx, 8                       ; convert back to 8.8 fixed point
    mov [mario_y], dx
    mov word [mario_vy], 0          ; stop falling
    mov byte [on_ground], 1         ; mark Mario as grounded
    mov byte [stomp_chain], 0       ; reset consecutive stomp combo on landing
    jmp .update_camera

.check_ceiling:
    ; --- MOVING UPWARD: CHECK IF MARIO'S HEAD HIT A BLOCK OR HUD BAR ---
    mov dx, [mario_y]
    shr dx, 8                       ; feet Y in pixels
    sub dx, SMALL_H                 ; subtract 16px to get Small Mario's head Y
    cmp byte [form], 0
    je .head_y_ok
    sub dx, TILE_SIZE               ; Super Mario is 32px tall -> head is 16px higher
.head_y_ok:
    cmp dx, HUD_HEIGHT              ; keep Mario below the top 16px blue HUD strip
    jge .test_ceiling_tile
    mov dx, HUD_HEIGHT + SMALL_H
    cmp byte [form], 0
    je .hud_clamp_done
    add dx, TILE_SIZE
.hud_clamp_done:
    shl dx, 8
    mov [mario_y], dx
    mov word [mario_vy], 0
    jmp .update_camera

.test_ceiling_tile:
    ; Test the horizontal center point above Mario's head
    mov bx, [mario_x]
    add bx, 8                       ; horizontal midpoint of Mario's 16px sprite
    call CheckPixelSolid
    jnc .update_camera              ; nothing solid above head -> keep rising

    ; Head hit a solid tile! Trigger block reaction (? block / brick) and rebound
    call HandleBlockBump
    and dx, 0FFF0h                  ; top of the bumped tile
    add dx, TILE_SIZE + SMALL_H     ; place Small Mario's feet directly below tile
    cmp byte [form], 0
    je .snap_head
    add dx, TILE_SIZE               ; adjust feet 16px lower if Super Mario
.snap_head:
    shl dx, 8                       ; convert back to 8.8 fixed point
    mov [mario_y], dx
    mov word [mario_vy], 0080h      ; slight downward bounce (0.5 px/frame)

    ; =========================================================================
    ; 5. ONE-WAY CAMERA SCROLLING (FOLLOW MARIO TO THE RIGHT)
    ; =========================================================================
.update_camera:
    ; Scroll camera once Mario passes the horizontal follow threshold (X = 160)
    mov ax, [mario_x]               ; whole-pixel X
    cmp ax, CAMERA_FOLLOW_X
    jbe .ump_done                   ; still in left half of screen -> keep camera at 0
    sub ax, CAMERA_FOLLOW_X         ; desired camera_x = mario_x - 160
    cmp ax, [camera_x]
    jle .ump_done                   ; camera never scrolls backward in classic Mario
    cmp ax, CAMERA_MAX
    jle .set_cam                    ; within level bounds -> update camera_x
    mov ax, CAMERA_MAX              ; clamp camera at end of level (640)
.set_cam:
    mov [camera_x], ax              ; ScrollScreenLeft in camera.asm handles fast shift!

.ump_done:
    pop si                          ; restore all saved registers
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : EraseMarioTrail
; Purpose  : fast background restore that redraws only the 2x3
;            map tiles overlapping Mario's previous frame so we
;            don't have to redraw all 231 tiles every frame
; Inputs   : prev_mario_x, prev_mario_y, prev_camera_x, map_working
; Outputs  : redraws the 6 tiles around Mario's old position
; Changes  : none (all registers including BP are preserved)
; ------------------------------------------------------------
EraseMarioTrail:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    ; Find starting map column and row covering Mario's previous sprite box
    mov cx, [prev_mario_x]
    shr cx, 4                       ; left tile col = prev_mario_x / 16
    mov di, [prev_mario_y]
    sub di, SUPER_H                 ; top of 32px Super Mario box
    shr di, 4                       ; top tile row = top_y / 16
    cmp di, 1
    jge .emt_row_ok
    mov di, 1                       ; never overwrite HUD row 0

.emt_row_ok:
    mov bp, 3                       ; redraw 3 rows vertically (covers 32px Super Mario)
.emt_row_loop:
    cmp di, MAP_ROWS
    jge .emt_done

    ; Compute screen Y = row * 16
    mov dx, di
    shl dx, 4

    ; Redraw 2 columns horizontally (covers 16px wide Mario across tile edges)
    push cx
    mov ah, 2                       ; 2 columns wide
.emt_col_loop:
    cmp cx, MAP_COLS
    jge .emt_next_row

    ; Compute screen X = (col * 16) - prev_camera_x
    mov bx, cx
    shl bx, 4
    sub bx, [prev_camera_x]

    ; Look up tile ID at (col, row) in map_working: index = row * 60 + col
    push ax
    mov ax, di
    mov si, ax
    shl si, 6                       ; row * 64
    shl ax, 2                       ; row * 4
    sub si, ax                      ; row * 60
    add si, cx                      ; row * 60 + col
    mov al, [map_working + si]
    call DrawTile
    pop ax

    inc cx
    dec ah
    jnz .emt_col_loop

.emt_next_row:
    pop cx
    inc di
    dec bp
    jnz .emt_row_loop

.emt_done:
    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; Module 10: Collision Detection
; Reorganized from the supplied Mario source.

; ------------------------------------------------------------
; Name     : CheckPixelSolid
; Purpose  : converts world pixel (BX, DX) to a map tile and
;            checks if that tile blocks Mario (also collects
;            floating coins automatically on touch)
; Inputs   : BX = world X (pixels), DX = world Y (pixels)
; Outputs  : CF = 1 if tile is solid, CF = 0 if passable
; Changes  : none
; ------------------------------------------------------------
CheckPixelSolid:
    push ax
    push bx
    push dx

    cmp dx, 0
    jl .not_solid
    cmp dx, VISIBLE_H
    jge .not_solid

    shr bx, 4                       ; tile column = world_x / 16
    shr dx, 4                       ; tile row    = world_y / 16
    cmp bx, MAP_COLS
    jge .not_solid
    cmp dx, MAP_ROWS
    jge .not_solid

    ; Compute flat map index: index = row * 60 + col
    mov ax, dx
    mov dl, MAP_COLS
    mul dl                          ; AX = row * MAP_COLS
    add ax, bx                      ; AX = row * MAP_COLS + col
    mov bx, ax
    mov al, [map_working + bx]      ; read tile code from working map

    ; Collect floating coins immediately if Mario touches a coin tile
    cmp al, TILE_COIN
    jne .test_solid
    mov byte [map_working + bx], TILE_SKY ; erase coin from map
    mov byte [need_redraw], 1       ; trigger redraw so coin disappears
    call AddCoinAndScore            ; +1 coin and +200 points
    clc                             ; coins do not block movement (CF = 0)
    jmp .cps_done

.test_solid:
    call IsSolidTile                ; Module 3 helper: sets CF = 1 if solid
    jmp .cps_done

.not_solid:
    clc                             ; CF = 0 (passable)
.cps_done:
    pop dx
    pop bx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : CheckMarioEnemyCollisions
; Purpose  : checks overlap between Mario and active enemies:
;            - Stomping from above defeats enemy & bounces Mario
;            - Side hit shrinks Super Mario or kills Small Mario
; ------------------------------------------------------------
CheckMarioEnemyCollisions:
    push ax
    push bx
    push cx
    push dx
    push si

    cmp byte [game_state], STATE_PLAYING
    jne near .cmec_done

    ; Count down post-hit invulnerability frames if active
    cmp word [invuln_timer], 0
    je .scan_enemies
    dec word [invuln_timer]

.scan_enemies:
    mov si, enemies
    mov cx, MAX_ENEMIES
.col_loop:
    cmp byte [si + EN_TYPE], ENEMY_NONE
    je near .next_col

    ; Horizontal AABB check: |mario_x - enemy_x| < 12
    mov ax, [mario_x]
    sub ax, [si + EN_X]
    cmp ax, 12
    jge near .next_col
    cmp ax, -12
    jle near .next_col

    ; Vertical overlap check (mario_y = feet, enemy_y = feet)
    mov dx, [mario_y]
    shr dx, 8                   ; Mario feet Y
    mov bx, [si + EN_Y]         ; Enemy feet Y

    ; Mario feet must be below enemy head (enemy_y - 14)
    mov ax, bx
    sub ax, 14
    cmp dx, ax
    jl near .next_col

    ; Mario head must be above enemy feet
    mov ax, dx
    sub ax, SMALL_H
    cmp byte [form], 0
    je .chk_head
    sub ax, TILE_SIZE
.chk_head:
    cmp ax, bx
    jg near .next_col

    ; --- OVERLAP CONFIRMED! Check if Mario is stomping from above ---
    cmp word [mario_vy], 0
    jle .hurt_mario             ; moving upward or flat -> not a stomp
    mov ax, bx
    sub ax, 6                   ; top 6 pixels of enemy = stomp zone
    cmp dx, ax
    jg .hurt_mario              ; Mario's feet are too low -> side hit

    ; Stomp successful! Defeat enemy, bounce Mario, and award points
    mov byte [si + EN_TYPE], ENEMY_NONE
    mov word [mario_vy], STOMP_BOUNCE
    mov byte [on_ground], 0
    mov byte [pose], 2
    push si
    mov si, sfx_stomp
    call PlaySound
    pop si

    ; Award combo stomp points from stomp_points table
    push bx
    mov bl, [stomp_chain]
    cmp bl, STOMP_MAX - 1
    jbe .stomp_idx_ok
    mov bl, STOMP_MAX - 1
.stomp_idx_ok:
    xor bh, bh
    shl bx, 1
    mov ax, [stomp_points + bx]
    xor dx, dx
    call AddScore
    inc byte [stomp_chain]
    pop bx
    jmp .next_col

.hurt_mario:
    ; Ignore damage if Mario still has invulnerability safety frames
    cmp word [invuln_timer], 0
    jne .next_col

    ; If Super Mario, shrink back to Small Mario with safety frames
    cmp byte [form], 0
    je .fatal_hit
    mov byte [form], 0
    mov byte [hp], 1
    mov word [invuln_timer], INVULN_FRAMES
    push si
    mov si, sfx_hurt
    call PlaySound
    pop si
    jmp .next_col

.fatal_hit:
    call KillMario
    jmp .cmec_done

.next_col:
    add si, EN_SIZE
    dec cx
    jnz near .col_loop

.cmec_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
Module 11: Enemies and Shells
; Reorganized from the supplied Mario source.

; Initial enemy placements across the 960px level
enemy_spawn_table:
    db ENEMY_GOOMBA
    dw 240, 160
    db ENEMY_GOOMBA
    dw 380, 160
    db ENEMY_KOOPA
    dw 520, 160
    db ENEMY_GOOMBA
    dw 620, 160
    db ENEMY_KOOPA
    dw 760, 160

ENEMY_SPAWN_COUNT EQU 5

; Initialize all enemies
InitEnemies:
    push ax
    push bx
    push cx
    push si
    push di

    mov di, enemies
    mov cx, MAX_ENEMIES * EN_SIZE
    xor al, al

.clear_loop:
    mov [di], al
    inc di
    loop .clear_loop

    mov si, enemy_spawn_table
    mov di, enemies
    mov cx, ENEMY_SPAWN_COUNT

.spawn_loop:
    mov al, [si]
    mov [di + EN_TYPE], al
    mov byte [di + EN_STATE], ENS_WALK

    mov ax, [si + 1]
    mov [di + EN_X], ax

    mov ax, [si + 3]
    mov [di + EN_Y], ax

    cmp byte [di + EN_TYPE], ENEMY_KOOPA
    je .set_koopa_spd

    mov word [di + EN_SPEED], GOOMBA_SPEED
    jmp .dir_init

.set_koopa_spd:
    mov word [di + EN_SPEED], KOOPA_SPEED

.dir_init:
    mov byte [di + EN_DIR], 1
    mov byte [di + EN_TIMER], 0
    mov word [di + EN_VY], 0

    add si, 5
    add di, EN_SIZE
    loop .spawn_loop

    pop di
    pop si
    pop cx
    pop bx
    pop ax
    ret


; Update enemy movement and direction
UpdateEnemies:
    push ax
    push bx
    push cx
    push dx
    push si

    cmp byte [game_state], STATE_PLAYING
    jne near .ue_done

    mov si, enemies
    mov cx, MAX_ENEMIES

.enemy_loop:
    cmp byte [si + EN_TYPE], ENEMY_NONE
    je near .next_enemy

    mov ax, [si + EN_X]
    mov bx, [camera_x]
    sub bx, LEFT_BEHIND

    cmp ax, bx
    jl near .despawn_enemy

    mov bx, [camera_x]
    add bx, SCREEN_W + 48

    cmp ax, bx
    jg near .next_enemy

    mov ax, [si + EN_SPEED]
    add [si + EN_TIMER], al
    mov al, ah
    xor ah, ah
    adc ax, 0

    cmp ax, 0
    je near .next_enemy

    cmp byte [si + EN_DIR], 1
    jne .move_right

    ; Move enemy left
    sub [si + EN_X], ax
    mov bx, [si + EN_X]

    cmp bx, 2
    jle .turn_right

    mov dx, [si + EN_Y]
    sub dx, 4
    call CheckPixelSolid
    jc .turn_right

    mov dx, [si + EN_Y]
    add dx, 2
    call CheckPixelSolid
    jnc .turn_right

    jmp .next_enemy

.turn_right:
    mov byte [si + EN_DIR], 0
    jmp .next_enemy

.move_right:
    add [si + EN_X], ax
    mov bx, [si + EN_X]
    add bx, 15

    cmp bx, LEVEL_W_PX - 2
    jge .turn_left

    mov dx, [si + EN_Y]
    sub dx, 4
    call CheckPixelSolid
    jc .turn_left

    mov dx, [si + EN_Y]
    add dx, 2
    call CheckPixelSolid
    jnc .turn_left

    jmp .next_enemy

.turn_left:
    mov byte [si + EN_DIR], 1
    jmp .next_enemy

.despawn_enemy:
    mov byte [si + EN_TYPE], ENEMY_NONE

.next_enemy:
    add si, EN_SIZE
    dec cx
    jnz near .enemy_loop

.ue_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Restore background behind enemies
EraseEnemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov si, enemies
    mov cx, MAX_ENEMIES

.ee_loop:
    cmp byte [si + EN_TYPE], ENEMY_NONE
    je near .ee_next

    mov ax, [si + EN_X]
    sub ax, [camera_x]

    cmp ax, -16
    jle near .ee_next

    cmp ax, SCREEN_W
    jge near .ee_next

    push cx
    push si

    mov bx, [si + EN_X]
    shr bx, 4

    mov di, [si + EN_Y]
    sub di, 16
    shr di, 4

    cmp di, 1
    jge .ee_row_ok

    mov di, 1

.ee_row_ok:
    mov ch, 2

.ee_r:
    cmp di, MAP_ROWS
    jge .ee_end_tile

    mov dx, di
    shl dx, 4

    push bx
    mov cl, 2

.ee_c:
    cmp bx, MAP_COLS
    jge .ee_next_r

    mov ax, di
    mov si, ax
    shl si, 6
    shl ax, 2
    sub si, ax
    add si, bx

    mov al, [map_working + si]

    push bx
    shl bx, 4
    sub bx, [prev_camera_x]
    call DrawTile
    pop bx

    inc bx
    dec cl
    jnz .ee_c

.ee_next_r:
    pop bx
    inc di
    dec ch
    jnz .ee_r

.ee_end_tile:
    pop si
    pop cx

.ee_next:
    add si, EN_SIZE
    dec cx
    jnz near .ee_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Draw Goomba and Koopa enemies
DrawSimpleEnemies:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov di, enemies
    mov cx, MAX_ENEMIES

.dse_loop:
    cmp byte [di + EN_TYPE], ENEMY_NONE
    je near .dse_next

    mov bx, [di + EN_X]
    sub bx, [camera_x]

    cmp bx, 0
    jl near .dse_next

    cmp bx, SCREEN_W - 16
    jg near .dse_next

    mov dx, [di + EN_Y]
    sub dx, 16

    push cx

    cmp byte [di + EN_TYPE], ENEMY_KOOPA
    je .draw_koopa

    ; Draw Goomba
    add bx, 1
    add dx, 2
    mov cx, 14
    mov si, 14
    mov al, 0
    call DrawBox

    add bx, 1
    add dx, 1
    mov cx, 12
    mov si, 8
    mov al, COL_GROUND
    call DrawBox

    add dx, 8
    mov cx, 12
    mov si, 4
    mov al, 14
    call DrawBox

    jmp .dse_done_one

.draw_koopa:
    ; Draw Koopa
    add bx, 1
    add dx, 1
    mov cx, 14
    mov si, 15
    mov al, 0
    call DrawBox

    add bx, 1
    add dx, 1
    mov cx, 12
    mov si, 9
    mov al, COL_PIPE
    call DrawBox

    add dx, 9
    mov cx, 12
    mov si, 4
    mov al, 14
    call DrawBox

.dse_done_one:
    pop cx

.dse_next:
    add di, EN_SIZE
    dec cx
    jnz near .dse_loop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Module 12: Blocks, Coins and Power-ups
; Reorganized from the supplied Mario source.

; HandleBlockBump manages coin blocks,
; mushroom blocks and breakable bricks.




HandleBlockBump:
    push ax
    push bx
    push dx

    shr bx, 4                       ; col = BX / 16
    shr dx, 4                       ; row = DX / 16
    mov ax, dx
    mov dl, MAP_COLS
    mul dl                          ; AX = row * 60
    add ax, bx                      ; AX = row * 60 + col
    mov bx, ax

    mov al, [map_working + bx]      ; check what kind of block Mario bumped
    cmp al, TILE_QCOIN
    je .hit_qcoin
    cmp al, TILE_QMUSH
    je .hit_qmush
    cmp al, TILE_BRICK
    je .hit_brick
    jmp .hbb_done

.hit_qcoin:
    mov byte [map_working + bx], TILE_EMPTY
    mov byte [need_redraw], 1       ; redraw so ?-block turns into empty block
    call AddCoinAndScore
    jmp .hbb_done

.hit_qmush:
    mov byte [map_working + bx], TILE_EMPTY
    mov byte [need_redraw], 1       ; redraw so ?-block turns into empty block
    mov byte [form], 1              ; 1 = Super Mario (32px tall)
    mov byte [hp], MAX_HP           ; 2 hit points
    push si
    mov si, sfx_powerup
    call PlaySound
    pop si
    mov ax, PTS_MUSHROOM            ; +1000 points
    xor dx, dx
    call AddScore
    jmp .hbb_done

.hit_brick:
    cmp byte [form], 0
    je .hbb_done
    mov byte [map_working + bx], TILE_SKY ; remove broken brick
    mov byte [need_redraw], 1       ; redraw so broken brick disappears
    mov ax, PTS_BRICK               ; +50 points
    xor dx, dx
    call AddScore

.hbb_done:
    pop dx
    pop bx
    pop ax
    ret

; ------------------------------------------------------------
; Name     : AddCoinAndScore
; Purpose  : adds 1 coin (awards 1-UP at 100 coins) and 200 points
; Inputs   : none
; Outputs  : updates coins, lives, and score_lo:score_hi
; Changes  : none
; ------------------------------------------------------------
AddCoinAndScore:
    push ax
    push dx
    push si
    mov si, sfx_coin
    call PlaySound
    pop si
    inc byte [coins]                ; add 1 coin
    cmp byte [coins], COINS_FOR_LIFE ; did we reach 100 coins?
    jl .coin_pts                    ; not yet -> award 200 points
    mov byte [coins], 0             ; reset coin counter back to 0
    cmp byte [lives], MAX_LIVES     ; cap lives at 99
    jge .coin_pts
    inc byte [lives]                ; award 1 extra life!
.coin_pts:
    mov ax, PTS_COIN                ; 200 points per coin
    xor dx, dx
    call AddScore
    pop dx
    pop ax
    ret
; Module 13: Score, Health, Lives and HUD
; Reorganized from the supplied Mario source.

hud_dirty       db 1
prev_hud_score  dw 0FFFFh
prev_hud_coins  db 0FFh
prev_hud_lives  db 0FFh

str_hud_labels  db "SCORE       COINS   LIVES   TIME HP", 0

; 5x7 Bitmap Font
font_5x7:
    db 00h,00h,00h,00h,00h,00h,00h
    db 20h,20h,20h,20h,20h,00h,20h
    times 13*7 db 00h
    db 08h,10h,10h,20h,40h,40h,80h

    ; Digits 0-9
    db 70h,88h,98h,0A8h,0C8h,88h,70h
    db 20h,60h,20h,20h,20h,20h,70h
    db 70h,88h,08h,30h,40h,80h,0F8h
    db 70h,88h,08h,30h,08h,88h,70h
    db 10h,30h,50h,90h,0F8h,10h,10h
    db 0F8h,80h,0F0h,08h,08h,88h,70h
    db 30h,40h,80h,0F0h,88h,88h,70h
    db 0F8h,08h,10h,20h,40h,40h,40h
    db 70h,88h,88h,70h,88h,88h,70h
    db 70h,88h,88h,78h,08h,10h,60h

    times 7*7 db 00h

    ; Alphabet A-Z
    db 20h,50h,88h,88h,0F8h,88h,88h
    db 0F0h,88h,88h,0F0h,88h,88h,0F0h
    db 70h,88h,80h,80h,80h,88h,70h
    db 0E0h,90h,88h,88h,88h,90h,0E0h
    db 0F8h,80h,80h,0F0h,80h,80h,0F8h
    db 0F8h,80h,80h,0F0h,80h,80h,80h
    db 70h,88h,80h,0B8h,88h,88h,78h
    db 88h,88h,88h,0F8h,88h,88h,88h
    db 70h,20h,20h,20h,20h,20h,70h
    db 38h,10h,10h,10h,10h,90h,60h
    db 88h,90h,0A0h,0C0h,0A0h,90h,88h
    db 80h,80h,80h,80h,80h,80h,0F8h
    db 88h,0D8h,0A8h,0A8h,88h,88h,88h
    db 88h,0C8h,0A8h,98h,88h,88h,88h
    db 70h,88h,88h,88h,88h,88h,70h
    db 0F0h,88h,88h,0F0h,80h,80h,80h
    db 70h,88h,88h,88h,0A8h,90h,68h
    db 0F0h,88h,88h,0F0h,0A0h,90h,88h
    db 70h,88h,80h,70h,08h,88h,70h
    db 0F8h,20h,20h,20h,20h,20h,20h
    db 88h,88h,88h,88h,88h,88h,70h
    db 88h,88h,88h,88h,88h,50h,20h
    db 88h,88h,88h,0A8h,0A8h,0D8h,88h
    db 88h,88h,50h,20h,50h,88h,88h
    db 88h,88h,50h,20h,20h,20h,20h
    db 0F8h,08h,10h,20h,40h,80h,0F8h


; Initialize HUD variables
InitUI:
    mov byte [hud_dirty], 1
    mov word [prev_hud_score], 0FFFFh
    mov byte [prev_hud_coins], 0FFh
    mov byte [prev_hud_lives], 0FFh
    ret


; Draw one character on the screen
DrawChar8:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    sub al, 32
    jb .dc_done

    cmp al, 58
    ja .dc_done

    xor ah, ah

    mov si, ax
    shl si, 3
    sub si, ax
    add si, font_5x7

    mov ch, 7

.dc_row:
    lodsb
    mov ah, al

    push bx
    mov di, 5

.dc_col:
    shl ah, 1
    jnc .dc_skip

    xor al, al
    mov al, cl

    push bx
    push dx
    push ax
    call PutPixel

.dc_skip:
    inc bx
    dec di
    jnz .dc_col

    pop bx
    inc dx
    dec ch
    jnz .dc_row

.dc_done:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Draw a complete text string
DrawString:
    push ax
    push bx
    push si

.ds_loop:
    lodsb
    cmp al, 0
    je .ds_done

    call DrawChar8
    add bx, 6
    jmp .ds_loop

.ds_done:
    pop si
    pop bx
    pop ax
    ret


; Convert number into digits and display
DrawNumber:
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov cl, ch
    xor ch, ch
    mov di, cx

    xor si, si
    mov cx, 10

.dn_div:
    xor dx, dx
    div cx

    add dl, '0'
    push dx

    inc si
    cmp si, di
    jb .dn_div

    mov cl, COL_TEXT
    mov dx, 8

.dn_print:
    pop ax
    call DrawChar8

    add bx, 6

    dec si
    jnz .dn_print

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret


; Update timer and HUD values
; Display complete 32-bit score as six digits
DrawFullScore:
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    push bp

    mov si, [score_lo]
    mov di, [score_hi]
    mov cx, 10
    mov bp, 6

.divide:
    xor dx, dx
    mov ax, di
    div cx
    mov di, ax

    mov ax, si
    div cx
    mov si, ax

    add dl, '0'
    push dx

    dec bp
    jnz .divide

    mov bp, 6
    mov cl, COL_TEXT
    mov dx, 8

.display:
    pop ax
    call DrawChar8

    add bx, 6
    dec bp
    jnz .display

    pop bp
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret
UpdateTimerAndHUD:
    push ax
    push bx
    push cx
    push dx
    push si

    cmp byte [game_state], STATE_PLAYING
    jne .chk_values

    inc byte [sec_ticks]

    cmp byte [sec_ticks], TICKS_PER_SEC
    jb .chk_values

    mov byte [sec_ticks], 0

    cmp word [time_left], 0
    je .time_up

    dec word [time_left]
    mov byte [hud_dirty], 1

    jmp .chk_values

.time_up:
    call KillMario

    cmp byte [game_state], STATE_PLAYING
    jne .chk_values

    mov word [time_left], LEVEL_TIME

.chk_values:
    mov ax, [score_lo]

    cmp ax, [prev_hud_score]
    jne .mark_dirty

    mov al, [coins]
    cmp al, [prev_hud_coins]
    jne .mark_dirty

    mov al, [lives]
    cmp al, [prev_hud_lives]
    jne .mark_dirty

    cmp byte [hud_dirty], 1
    jne near .uth_done

.mark_dirty:
    mov byte [hud_dirty], 1

    mov ax, [score_lo]
    mov [prev_hud_score], ax

    mov al, [coins]
    mov [prev_hud_coins], al

    mov al, [lives]
    mov [prev_hud_lives], al

    ; Draw HUD background
    push 0
    push 0
    push SCREEN_W
    push HUD_HEIGHT
    push COL_HUD
    call FillRect

    ; Draw HUD labels
    mov si, str_hud_labels
    mov bx, 16
    mov dx, 1
    mov cl, COL_TEXT
    call DrawString

       ; Display complete score
    mov bx, 16
    call DrawFullScore

    ; Display coins
    mov al, [coins]
    xor ah, ah
    mov bx, 76
    mov ch, 2
    call DrawNumber

    ; Display remaining lives
    mov al, [lives]
    xor ah, ah
    mov bx, 124
    mov ch, 2
    call DrawNumber

    ; Display remaining time
    mov ax, [time_left]
    mov bx, 172
    mov ch, 3
    call DrawNumber

    ; Display current health
    mov al, [hp]
    xor ah, ah
    mov bx, 220
    mov ch, 1
    call DrawNumber
.uth_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

AddScore:
    add [score_lo], ax              ; add lower 16 bits
    adc [score_hi], dx              ; add upper 16 bits + carry
    cmp word [score_hi], MAX_SCORE_HI ; compare high word against 000Fh
    jb .score_ok                    ; strictly below 999,999 -> done
    ja .cap_score                   ; above 999,999 -> clamp to max
    cmp word [score_lo], MAX_SCORE_LO ; high word matches -> check low word (423Fh)
    jbe .score_ok
.cap_score:
    mov word [score_hi], MAX_SCORE_HI ; clamp score to 999,999
    mov word [score_lo], MAX_SCORE_LO
.score_ok:
    ret

; Module 14: Sound Effects
; PC Speaker and Programmable Interval Timer
; Handles jump, coin, stomp, power-up, hurt and victory sounds.


snd_ptr         dw 0            ; pointer to active note table (0 = silent)
snd_timer       db 0            ; remaining frames for current note

; Note table format: dw PIT_DIVISOR, dw DURATION_FRAMES (0 = end of sound)
; PIT frequency = 1,193,182 Hz / divisor

sfx_jump:
    dw 5400, 2                  ; ~220 Hz (A3)
    dw 4050, 2                  ; ~294 Hz (D4)
    dw 3040, 3                  ; ~392 Hz (G4)
    dw 0

sfx_coin:
    dw 2415, 2                  ; ~494 Hz (B4)
    dw 1810, 5                  ; ~659 Hz (E5)
    dw 0

sfx_stomp:
    dw 7000, 2                  ; ~170 Hz
    dw 9500, 3                  ; ~125 Hz
    dw 0

sfx_powerup:
    dw 4560, 2                  ; ~262 Hz (C4)
    dw 3619, 2                  ; ~330 Hz (E4)
    dw 3043, 2                  ; ~392 Hz (G4)
    dw 2280, 4                  ; ~523 Hz (C5)
    dw 0

sfx_hurt:
    dw 3619, 3                  ; ~330 Hz (E4)
    dw 5423, 3                  ; ~220 Hz (A3)
    dw 7239, 4                  ; ~165 Hz (E3)
    dw 0

sfx_win:
    dw 4560, 3                  ; C4
    dw 3619, 3                  ; E4
    dw 3043, 3                  ; G4
    dw 2280, 7                  ; C5
    dw 0

; ------------------------------------------------------------
; PlaySound: queues note table DS:SI to start on next frame tick
; ------------------------------------------------------------
PlaySound:
    ; Stop previous sound
    call StopSound

    ; Check for valid sound pointer
    cmp si, 0
    je .ps_done

    ; Initialize new sound sequence
    mov [snd_ptr], si
    mov byte [snd_timer], 0

    ; Start playing immediately
    call UpdateSound

.ps_done:
    ret

; ------------------------------------------------------------
; StopSound: silences PC speaker (port 61h bits 0..1 = 0)
; ------------------------------------------------------------
StopSound:
    push ax
    mov word [snd_ptr], 0
    mov byte [snd_timer], 0
    in al, 61h
    and al, 0FCh
    out 61h, al
    pop ax
    ret

; ------------------------------------------------------------
; UpdateSound: called once per frame in .game_loop
; ------------------------------------------------------------
UpdateSound:
    push ax
    push dx
    push si

    mov si, [snd_ptr]
    cmp si, 0
    je .us_done

    cmp byte [snd_timer], 0
    je .us_next_note
    dec byte [snd_timer]
    jnz .us_done

.us_next_note:
    mov ax, [si]                ; read PIT frequency divisor
    cmp ax, 0
    je .us_stop                 ; 0 = end of sound sequence

    mov dl, [si + 2]            ; read duration in frames
    mov [snd_timer], dl
    add word [snd_ptr], 4       ; advance 4 bytes (2 words) to next note

    ; Program PIT Channel 2 (square wave) and enable speaker
    push ax
    mov al, 0B6h
    out 43h, al
    pop ax
    out 42h, al                 ; low byte
    mov al, ah
    out 42h, al                 ; high byte

    in al, 61h
    or al, 03h                  ; gate speaker on
    out 61h, al
    jmp .us_done

.us_stop:
    call StopSound

.us_done:
    pop si
    pop dx
    pop ax
    ret

; Early dependency from Module 15: life-loss helper
; Module 15: Final Game Integration

KillMario:
    push si
    mov si, sfx_hurt
    call PlaySound
    pop si

    dec byte [lives]
    jz .game_over

    call InitMario

    mov word [time_left], LEVEL_TIME
    mov byte [sec_ticks], 0
    mov byte [hud_dirty], 1

    ret

.game_over:
    mov byte [game_state], STATE_GAMEOVER
    mov byte [hud_dirty], 1
    ret
; Final Game Integration

str_victory db "LEVEL COMPLETE", 0
str_gameover db "GAME OVER", 0
str_paused db "GAME PAUSED", 0
str_restart db "PRESS ENTER TO RESTART", 0
str_resume db "PRESS P TO RESUME", 0

pause_pressed db 0


; Initialize a new game
NewGame:
    call StopSound

    mov byte [lives], START_LIVES
    mov word [score_lo], 0
    mov word [score_hi], 0
    mov byte [coins], 0

    mov word [time_left], LEVEL_TIME
    mov byte [sec_ticks], 0
    mov byte [pause_pressed], 0

    call InitUI
    call ResetMap
    call InitMario
    call InitEnemies

    ret


; Check whether Mario reached the flagpole
CheckWinCondition:
    cmp byte [game_state], STATE_PLAYING
    jne .done

    mov ax, [mario_x]
    add ax, 8

    cmp ax, 55 * TILE_SIZE
    jb .done

    mov byte [game_state], STATE_WIN

    mov word [mario_vx], 0
    mov word [mario_vy], 0

    push ax
    push dx
    push si

    mov ax, 1000
    xor dx, dx
    call AddScore

    mov si, sfx_win
    call PlaySound

    pop si
    pop dx
    pop ax

.done:
    ret


; Handle pause and resume
HandlePause:
    mov al, SC_P
    call IsKeyDown
    jz .released

    cmp byte [pause_pressed], 1
    je .done

    mov byte [pause_pressed], 1

    cmp byte [game_state], STATE_PLAYING
    je .pause

    cmp byte [game_state], STATE_PAUSED
    jne .done

    mov byte [game_state], STATE_PLAYING
    ret

.pause:
    mov byte [game_state], STATE_PAUSED
    call StopSound
    ret

.released:
    mov byte [pause_pressed], 0

.done:
    ret


; Draw message for current game state
DrawGameMessage:
    cmp byte [game_state], STATE_WIN
    je .victory

    cmp byte [game_state], STATE_GAMEOVER
    je .gameover

    cmp byte [game_state], STATE_PAUSED
    je .paused

    ret

.victory:
    mov si, str_victory
    jmp .show

.gameover:
    mov si, str_gameover
    jmp .show

.paused:
    mov si, str_paused

.show:
    push 45
    push 72
    push 230
    push 48
    push 0
    call FillRect

    mov bx, 118
    mov dx, 84
    mov cl, COL_TEXT
    call DrawString

    cmp byte [game_state], STATE_PAUSED
    je .resume_text

    mov si, str_restart
    jmp .instruction

.resume_text:
    mov si, str_resume

.instruction:
    mov bx, 92
    mov dx, 102
    mov cl, COL_TEXT
    call DrawString

    ret


; Main program entry point
start:
    push cs
    pop ds
    cld

    call PhaseTestBuffer
    jc PhaseTestNoMemory

    call SetVideoMode
    call InstallHandlers
    call NewGame


; Main game loop
.loop:
    call WaitNextFrame
    call UpdateSound

    ; ESC exits the game
    mov al, SC_ESC
    call IsKeyDown
    jnz PhaseTestExit

    ; Handle pause and resume
    call HandlePause

    cmp byte [game_state], STATE_PLAYING
    je .playing

    cmp byte [game_state], STATE_PAUSED
    je .draw

    ; ENTER restarts after victory or game over
    mov al, SC_ENTER
    call IsKeyDown
    jz .draw

    call NewGame
    jmp .draw


.playing:
    call UpdateMarioPhysics
    call UpdateEnemies
    call CheckMarioEnemyCollisions
    call CheckWinCondition


; Render complete game frame
.draw:
    call PhaseTestClear
    call RenderLevel
    call DrawEnemies
    call DrawMario

    mov byte [hud_dirty], 1
    call UpdateTimerAndHUD

    call DrawGameMessage
    call FlipFullBuffer

    jmp .loop

PhaseTestExit:
    call RestoreHandlers
    call StopSound
    call SetTextMode
    mov ax, 4C00h
    int 21h
; Practice harness: check the original buffer placement against PSP memory limit.
PhaseTestBuffer:
    mov ax, cs
    add ax, 1000h
    jc .fail
    mov [fb_seg], ax
    add ax, 0FA0h               ; 64000 bytes = 0FA0h paragraphs
    jc .fail
    cmp ax, [cs:2]              ; PSP end of allocated memory (exclusive)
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
    mov es, [fb_seg]
    xor di, di
    xor ax, ax
    mov cx, SCREEN_W * SCREEN_H / 2
    cld
    rep stosw
    pop es
    pop di
    pop cx
    pop ax
    ret

PhaseTestNoMemory:
    mov dx, phase_no_memory_msg
    mov ah, 09h
    int 21h
    mov ax, 4C01h
    int 21h
phase_no_memory_msg db 'Not enough DOS memory for frame buffer.$'

