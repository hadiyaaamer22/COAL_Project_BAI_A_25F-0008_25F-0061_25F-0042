# Mario Engine 8086

## Computer Organization and Assembly Language (COAL) - Semester Project

## 1. Project Overview

Mario Engine 8086 is a side-scrolling platform game written in Assembly Language for the DOS environment. The project demonstrates concepts of computer organization, graphics programming, memory management, hardware interrupts, player movement, collision detection and game state management.

The project is organized into 15 modules and five development phases.

## 2. Team Members and Contributions

| Name | Roll Number | Assigned Modules |
|---|---|---|
| Hadiya Aamer | 25F-0008 | 1, 4, 7-A, 9, 10, 14 |
| Habiba Naeem | 25F-0061 | 2, 5, 7-B, 11, 12, 15 |
| Alina Afzal | 25F-0042 | 3, 6, 8, 13, Final HUD Improvements |

### Hadiya Aamer -  25F-0008

- Module 1: Program Skeleton and Build Setup
- Module 4: Sprite Rendering
- Module 7-A: Keyboard State Management
- Module 9: Player Movement and Physics
- Module 10: Collision Detection
- Module 14: PC Speaker Sound Effects

### Habiba Naeem - 25F-0061

- Module 2: Video Mode and Colours
- Module 5: Frame Buffer and Block Operations
- Module 7-B: Keyboard Interrupt Handler
- Module 11: Enemies and Shells
- Module 12: Blocks, Coins and Power-ups
- Module 15: Win, Lose, Restart and Clean Exit

### Alina Afzal -  25F-0042

- Module 3: Level Map and Tile Drawing
- Module 6: Camera and Scrolling
- Module 8: Timer and Game Clock
- Module 13: Score, Health, Lives and HUD
- Final HUD Improvements
- 32-bit Score Display Improvement

## 3. Phase-wise Development

| Phase | Hadiya Aamer | Habiba Naeem | Alina Afzal |
|---|---|---|---|
| Phase 1 | Module 1 | Module 2 | Module 3 |
| Phase 2 | Module 4 | Module 5 | Module 6 |
| Phase 3 | Module 7-A | Module 7-B | Module 8 |
| Phase 4 | Modules 9 and 10 | Modules 11 and 12 | Module 13 |
| Phase 5 | Module 14 | Module 15 | Final HUD Improvements |

All three members used their individual GitHub accounts. The module integration and modification history is maintained through descriptive commits across the five development phases.

## 4. Tools and Technologies

- Assembly Language
- NASM Assembler
- DOSBox Emulator
- VGA Mode 13h
- BIOS and DOS Interrupts
- Programmable Interval Timer (PIT)
- Git and GitHub

## 5. Build and Run Instructions

### Requirements

- NASM Assembler
- DOSBox Emulator

### Step 1: Download the Project

Download the repository and extract it into a folder.

Make sure NASM is available in the project directory or
configured in the system PATH.

### Step 2: Mount the Project Folder

Open DOSBox and enter:

```dos
mount c C:\COAL_PROJECT1\COAL_PROJECT1
c:
```

Replace the folder path with your actual project location.

### Step 3: Compile the Game

Using a DOS-compatible NASM executable, enter:

```dos
nasm -f bin src\mario.asm -o MARIO.COM -i src\
```

Alternatively, run build.bat from the project directory
using a compatible NASM installation.

### Step 4: Run the Game

```dos
MARIO.COM
```

Press Enter to start the game.
Press Escape to exit to DOS.

## 6. Game Controls

| Key | Function |
|---|---|
| Left Arrow | Move Mario left |
| Right Arrow | Move Mario right |
| Spacebar | Jump |
| Left Shift | Run or sprint |
| P | Pause or resume the game |
| Enter | Restart after game over or victory |
| Escape | Exit the game |

## 7. Graphics and Display

The game uses VGA Mode 13h for graphics rendering.

| Specification | Value |
|---|---|
| Screen Resolution | 320 × 200 pixels |
| Colours | 256 |
| Tile Size | 16 × 16 pixels |
| Level Width | 960 pixels |
| Map Columns | 60 |
| Map Rows | 12 |
| Video Memory | A000h |
| HUD Height | 16 pixels |

The level consists of tiles, platforms, bricks, pipes, question blocks, coins, enemies and a winning area.

Horizontal camera scrolling follows the player's movement throughout the level.

## 8. Memory Management and Frame Buffer

The project uses double buffering to reduce screen flickering during graphics rendering.

Instead of drawing every object directly into VGA video memory, the game first draws the complete frame into a separate frame buffer in conventional memory.

### Memory Choices

- VGA video memory starts at segment A000h.
- The frame buffer requires 64,000 bytes.
- The frame buffer segment is calculated using CS + 1000h.
- The calculated frame buffer segment is stored in fb_seg.
- The required frame buffer memory is 0FA0h paragraphs.

### Memory Reservation

The DOS COM program uses memory already allocated to it by DOS.

The program calculates the starting segment of the frame buffer and checks its ending segment against the allocated memory boundary stored in the Program Segment Prefix (PSP).

If sufficient memory is available, the program continues execution. Otherwise, it displays a memory error and exits safely.

This approach avoids writing outside the memory allocated to the program.

### Frame Buffer Operations

The completed frame is transferred from the frame buffer to VGA video memory using REP MOVSW.

The full-screen transfer consists of 32,000 words, equivalent to 64,000 bytes.

This provides a structured rendering process and reduces visible flickering.

## 9. Hardware Interrupts

### Keyboard Interrupt - INT 09h

The keyboard interrupt handler detects key presses and releases. It maintains the keyboard state so the player can move, jump and perform other actions responsively.

### Timer Interrupt - INT 08h

The timer interrupt maintains game ticks and controls gameplay timing, frame updates and the countdown timer.

### Interrupt Restoration

The program restores the original keyboard and timer interrupt vectors before terminating.

## 10. Gameplay Features

The game includes routines for the following gameplay features:

- Player movement and jumping
- Gravity, acceleration and friction
- Horizontal camera scrolling
- Tile-based collision detection
- Goomba and Koopa enemies
- Enemy collision and stomping
- Question blocks and breakable bricks
- Coin collection
- Mushroom power-ups
- Player health and lives
- Score calculation
- Countdown timer
- Victory and game over conditions
- Game restart and clean exit
- PC speaker sound effects

## 11. Game States

The final integration is designed around the following game states:

| Game State | Description |
|---|---|
| Playing | Normal gameplay, including movement, enemies and collisions |
| Paused | Player movement and gameplay updates are temporarily stopped |
| Win | The player reaches the winning condition |
| Game Over | The player loses all available lives |
| Exit | Interrupts and video settings are restored before termination |

The player can restart the game after victory or game over by pressing Enter.

Additional state constants are present in the source code for possible extended state handling.

## 12. Score, Health, Lives and HUD

The Heads-Up Display (HUD) is located at the top of the game screen.

It displays:

- Player score
- Collected coins
- Remaining lives
- Remaining time
- Player health

The player starts with three lives and a level timer of 300 seconds.

The score is stored using two 16-bit words to support 32-bit score calculations. The final HUD improvement includes a six-digit score display routine.

## 13. Sound Effects

The game uses the PC speaker and Programmable Interval Timer to generate sound effects.

Sound routines are provided for:

- Jumping
- Collecting coins
- Stomping enemies
- Collecting power-ups
- Receiving damage
- Winning the game

The sound system is updated during the game loop to avoid blocking normal gameplay.

The speaker is stopped before exiting the program.

## 14. Debug Keys

No additional debug keys have been intentionally introduced during the phase-wise integration.

The game uses the controls listed in the Game Controls section.

## 15. Additional and Bonus Features

The project includes the following additional features:

- Pause and resume functionality
- PC speaker sound effects
- Smooth horizontal camera movement
- Double-buffered graphics rendering
- Bitmap font rendering
- Player health display
- 32-bit score handling
- Game restart functionality

## 16. Deviations from the Project Manual

The project uses cumulative assembly files for phase-wise development.

Each phase preserves the previous phase's code and integrates additional modules.

The final integration uses a full-frame rendering approach, with the HUD and gameplay graphics drawn into the same frame buffer before displaying the completed frame.

The final game loop uses integrated pause, restart, victory and game over handling.

Compliance with the manual's exact control definitions and complete gameplay specifications requires final verification.

## 17. Known Limitations

- The game currently focuses on a single level.
- Graphics are limited to the 320 × 200 resolution of VGA Mode 13h.
- Audio is limited to PC speaker sound effects.
- The score display is limited to six decimal digits.
- Execution requires a compatible DOS environment and sufficient conventional memory.
- Final compilation and complete gameplay testing remain to be verified.
- All enemy behaviours, shell mechanics and game state transitions require final runtime testing.

## 18. Project Files

```text
super-mario-engine/
|
|-- phases/
|   |-- phase1.asm
|   |-- phase2.asm
|   |-- phase3.asm
|   |-- phase4.asm
|   |-- phase5.asm
|
|-- src/
|   |-- mario.asm
|   |-- video.asm
|   |-- level.asm
|   |-- sprites.asm
|   |-- camera.asm
|   |-- input.asm
|   |-- physics.asm
|   |-- collide.asm
|   |-- enemies.asm
|   |-- items.asm
|   |-- ui.asm
|   |-- sound.asm
|   |-- states.asm
|   |-- polish.asm
|
|-- build.bat
|-- README.md
```

The src directory contains the modular game source code.

The phases directory preserves the five development
stages and module integration history.

The build.bat file assembles the modular source code
into the MARIO.COM executable.
## 19. GitHub Collaboration

The project uses a shared GitHub repository with three individual contributors.

Each member has contributed through a separate GitHub account. Descriptive commit messages are used to document module integration, updates and improvements.

The repository maintains the version history of all five development phases.

## 20. Source Attribution

The project snapshots are derived from the supplied Mario source archive and its module-based refactoring, with AI-assisted explanations and integration changes.

Original source attribution is preserved in the assembly files. The repository history records the integration and modification work performed during each development phase.

## 21. Testing Status

- Assembler: NASM 0.98.38
- Emulator: DOSBox 0.74-3
- Source code compilation: Successful
- Game launch: Successful
- Title screen rendering: Successful
- Initial HUD rendering: Successful

The modular source code was successfully compiled
and executed in DOSBox.
**Team Members**

- Hadiya Aamer - 25F-0008
- Habiba Naeem - 25F-0061
- Alina Afzal - 25F-0042
