<!---
This file is used to generate your project datasheet.
-->

## How it works

This is my Assignment 20 traffic light controller (based on the fpga4student.com design, with my changes) put on a Tiny Tapeout tile. A busy highway crosses a quiet farm road. The highway stays green until the car sensor C sees a car on the farm road. The lights then go through highway yellow (3 s), farm green (10 s) and farm yellow (3 s) and back to highway green.

It is a four-state Moore machine. Each light is a 3-bit code {red, yellow, green}. My changes to the original code:

- The highway gets a minimum green of 5 s even when a car is always waiting.
- A seconds-left output counts down the time left in the current light (0 means the highway is green with no time limit).
- Every register uses the active-low reset, and the 1 s timer restarts on every light change.
- The 1 s tick is made from the 10 MHz clock (10,000,000 cycles). For testing, ui[1] (fast) makes one second last only 4 clocks.

## How to test

Reset the design with rst_n. Set ui[1] = 1 for fast mode or 0 for real time. With ui[0] (C) low, the highway light (uo[0] to uo[2]) stays green and the farm light (uo[3] to uo[5]) stays red. Set C high: the lights change through yellow to farm green and back, and uio[0] to uio[3] show the seconds left. If C stays high, the highway still stays green for 5 s before the next change. The cocotb test runs a full cycle in fast mode and checks every light time.

## External hardware

None needed. LEDs on uo[0] to uo[5] (red, yellow and green for each road), a switch for C and a 7-segment display on uio[0] to uio[3] make a good demo.
