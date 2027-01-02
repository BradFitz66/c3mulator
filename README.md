# C3mulator

An actually (somewhat) working gameboy emulator written in C3.
Can run tetris, dr mario, solar striker, links awakening, and super mario land
Will load ROMs with unsupported types, though they may not run correctly. I have experienced hardlocks when loading ROMs like Pokemon Red, forcing a restart of the program. 

Controls:
Directional Pad: WASD

A/B = LShift/Space

Start/Selext = Z/X

Pause/Unpause = P

Step one tick while paused = N


# Features
* A basic debugger
* Save states (probably buggy, seemed to work fine for me)
* Basic CPU, memory bus, MBC1, and PPU emulation (potentially inaccurate timings, interrupts, etc)
* A very crusty and not feature complete imgui binding w/ SDL3 support.

# Accuracy
lol. lmao. (it passes the cpu instrs blargg test atleast!)

# Disclaimer
Pretty much just a port of https://www.youtube.com/@drudgerist 's excellent "How To Write An Emulator" series. Most of the differences come down to my basic debugger and the programming language difference.

# Screenshots
<img width="1277" height="714" alt="image" src="https://github.com/user-attachments/assets/435d0960-f016-4c31-81b5-d62554187db1" />
<img width="790" height="692" alt="image" src="https://github.com/user-attachments/assets/03d96fd1-d7fb-4c63-8147-51df8b7db4de" />
