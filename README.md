# Assembly Final Project

**Course**: Assembly Language and System Programming

## Overview
This project is a console-based, Survivor-style Roguelike game developed entirely in Assembly Language. Operating from a top-down perspective, the player must navigate the console window to survive endless waves of enemies that continuously spawn from the screen borders. The primary objective is to survive for as long as possible while defeating enemies to achieve a high score.

## Gameplay Instructions
* **Movement:** Control your character's movement using the `W`, `A`, `S`, and `D` keys.
* **Combat:** Press `J` to shoot a bullet in the direction your character is currently facing.
* **Mechanics:** Enemies will disappear when struck by your bullets. Be careful, as the player loses health points upon physical contact with any enemy. Accumulate points by slaying enemies; the game ends when your health drops to zero.

## Technologies and Libraries
* **Programming Language:** x86 Assembly Language (MASM).
* **Libraries Used:** * `Irvine32.inc`: Utilized for fundamental console input/output operations and random number generation (`RandomRange`).
    * **Windows API** (`windows.inc`, `user32.inc`, `kernel32.inc`): Employed for advanced system-level interactions, particularly for reading asynchronous keyboard states.