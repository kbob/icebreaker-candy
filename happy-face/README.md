
iCEBreaker Sprite Animation — Documentation
Overview

This Verilog design implements a simple animated 8×8 RGB sprite (a “smiley face”) on an iCEBreaker FPGA connected to a 64×64 RGB LED panel.

The animation is driven by a frame counter from the included led_main controller (part of the iCEBreaker demo framework).
The sprite can either:

Stay at a fixed position (manual mode), or

Move along a programmable route made of discrete waypoints (route mode).

The project uses only standard Verilog-2001 syntax, fully compatible with Yosys and nextpnr, with no SystemVerilog extensions or fancy array initialization.

File Structure

This file defines two modules:

Module	Purpose
top	Connects the main clock, button, and LED panel pins. Instantiates the panel driver (led_main).
painter	Generates RGB pixel data for the 64×64 panel. Draws and animates the sprite according to configuration.
How It Works
1. The top module
module top (
    input CLK,
    input BTN_N,
    output [15:0] LED_PANEL
);


CLK — Main FPGA clock input.

BTN_N — Active-low reset button.

LED_PANEL — 16-bit bus connected to the RGB matrix panel driver.

It instantiates led_main, which handles:

Panel scanning, PWM timing, and frame counting.

Passing coordinates (x,y) and a frame counter to the painter module.

You normally don’t modify top — all customization happens in painter.

2. The painter module
module painter(
    input clk,
    input reset,
    input [9:0] frame,
    input [7:0] subframe,
    input [5:0] x,
    input [5:0] y,
    output [2:0] rgb
);


This module defines what color each pixel (x,y) should be for the current frame.

frame increments continuously and drives animation timing.

(x,y) are pixel coordinates (0–63 each).

rgb outputs 3 bits of color: {R,G,B}.

Configuration Parameters

At the top of the module, the key settings are:

// 0 = fixed position, 1 = follow route
localparam ROUTE_MODE = 1'b1;

// Manual position (if ROUTE_MODE = 0)
localparam [5:0] MAN_X = 6'd20;
localparam [5:0] MAN_Y = 6'd28;

// Animation speed (higher bits -> slower)
wire [4:0] step_idx = frame[8:4];

ROUTE_MODE

1'b0: Sprite stays at a fixed location (MAN_X, MAN_Y).

1'b1: Sprite follows a custom route defined below.

MAN_X, MAN_Y

Manual coordinates (0–63 each) for sprite origin on the 64×64 grid.

step_idx

Determines how fast the route updates:

frame[8:4]: moderate speed (changes every ~16 frames).

Use [7:3] for faster motion.

Use [9:5] or [10:6] for slower movement.

Sprite Definition

The sprite pattern is stored directly in the code as an 8×8 bitmap inside a function:

case (ry)
    0: row = 8'b00111100;
    1: row = 8'b01000010;
    ...
endcase


Each line corresponds to one horizontal row of 8 pixels.
A bit value of 1 lights up that pixel.
The default pattern is a smiley face.

To change it:

Edit the 8 binary rows (8'b...) to design a new shape.

Each row must have exactly 8 bits.

Custom Routes

The route is a list of 32 waypoints defined in two functions:
wp_x() for X coordinates and wp_y() for Y coordinates.

function automatic [5:0] wp_x;
    input [4:0] idx;
    begin
        case (idx)
            5'd0: wp_x = 6'd4;
            5'd1: wp_x = 6'd8;
            ...
        endcase
    end
endfunction


Each waypoint defines where the sprite should be at a given time step.

The current step index (step_idx) selects which coordinate pair (x,y) to use.

Once idx exceeds the number of entries, the animation loops automatically.

To Create Your Own Route:

Modify both wp_x() and wp_y() so they have the same number of entries.

Each case value (like 5'd0, 5'd1, etc.) represents one frame position.

Assign X and Y positions (0–63) for each step.

Example:
To make a diagonal line:

5'd0: wp_x = 6'd4;  5'd0: wp_y = 6'd4;
5'd1: wp_x = 6'd8;  5'd1: wp_y = 6'd8;
5'd2: wp_x = 6'd12; 5'd2: wp_y = 6'd12;

Output Color

At the end:

assign rgb = spr_on ? 3'b011 : 3'b000;


When the sprite pixel is “on,” the output is cyan (G+B bits set).

Otherwise, the pixel is black (off).

You can change the color by adjusting these 3 bits:

RGB bits	Color
3'b100	Red
3'b010	Green
3'b001	Blue
3'b011	Cyan
3'b101	Magenta
3'b110	Yellow
3'b111	White
How to Modify the Behavior
What you want	What to change
Keep sprite fixed	ROUTE_MODE = 1'b0 and edit MAN_X, MAN_Y
Make it move faster/slower	Adjust bits in step_idx = frame[...]
Change the path	Edit waypoints in wp_x() and wp_y()
Change sprite image	Modify binary pattern in the sprite8_on function
Change sprite color	Edit assign rgb = ...
Change size of sprite	Expand bitmap to 11×11 or 16×16 and adjust dimensions inside sprite8_on
Hardware Requirements

iCEBreaker FPGA board.

64×64 RGB LED panel compatible with led_main.

Yosys + nextpnr + icepack toolchain.

Synthesize with:

yosys -ql build.log -p 'synth_ice40 -top top -json bitmap.json' bitmap.v
nextpnr-ice40 --up5k --package sg48 --pcf icebreaker.pcf --json bitmap.json --asc bitmap.asc
icepack bitmap.asc bitmap.bin
iceprog bitmap.bin

Summary
Feature	Description
Sprite size	8×8 pixels
Panel size	64×64 pixels
Color depth	3 bits (RGB 1:1:1)
Modes	Manual / Route
Route length	32 waypoints
Route speed	Adjustable via frame bits
Toolchain	Yosys + nextpnr
FPGA compatibility	iCEBreaker / iCE40UP5K
In plain English

You can draw an 8×8 shape, pick where it starts, and tell it exactly which path to follow — step by step.
Each step’s (x,y) coordinates are written by hand inside the case tables.
Change the bits, recompile, and the sprite will march wherever you tell it.

It’s like old-school pixel art animation — except it’s running in hardware.