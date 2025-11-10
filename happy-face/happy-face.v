`default_nettype none

// =============================================================
// TOP for iCEBreaker with RGB 64x64 panel (3 bits per pixel)
// and a painter that draws an 8x8 sprite following a route.
// =============================================================

`include "../include/led-delay.v"

module top (
    input         CLK,
    input         BTN_N,        // active-low reset button
    output [15:0] LED_PANEL
);

    // Panel controller (already in your repo)
    led_main #(
        .DELAY(2)
    ) main (
        .CLK(CLK),
        .resetn_btn(BTN_N),
        .LED_PANEL(LED_PANEL)
    );

endmodule


// =============================================================
// Painter: 8x8 sprite with:
//   - MANUAL mode: fixed position (MAN_X, MAN_Y)
//   - ROUTE mode: follows waypoints defined in wp_x/wp_y
// Fully Yosys-friendly (no modern initializations).
// =============================================================
module painter(
    input        clk,
    input        reset,         // active high
    input  [9:0] frame,         // provided by led_main
    input  [7:0] subframe,      // not used here, kept for interface compatibility
    input  [5:0] x,             // 0..63
    input  [5:0] y,             // 0..63
    output [2:0] rgb            // {R,G,B} 1 bit per channel
);
    // =========================
    // QUICK CONFIGURATION
    // =========================
    // 0 = fixed position; 1 = follow route
    localparam ROUTE_MODE = 1'b1;

    // Fixed position if ROUTE_MODE=0
    localparam [5:0] MAN_X = 6'd20;
    localparam [5:0] MAN_Y = 6'd28;

    // Speed / step index: use higher bits of frame for slower movement
    // step_idx = 0..31 (5 bits) => 32 waypoints
    wire [4:0] step_idx = frame[8:4]; // moves slower using higher bits

    // =========================
    // 8x8 SPRITE (smiley face)
    // =========================
    function automatic sprite8_on;
        input [5:0] px,py, x0,y0; // global pixel and sprite origin
        reg [2:0] rx, ry;
        reg [7:0] row;
        begin
            sprite8_on = 1'b0;
            if (px>=x0 && px<x0+8 && py>=y0 && py<y0+8) begin
                rx = px - x0;
                ry = py - y0;
                case (ry)
                    0: row = 8'b00111100;
                    1: row = 8'b01000010;
                    2: row = 8'b10100101;
                    3: row = 8'b10000001;
                    4: row = 8'b10100101;
                    5: row = 8'b10011001;
                    6: row = 8'b01000010;
                    7: row = 8'b00111100;
                    default: row = 8'b00000000;
                endcase
                sprite8_on = row[7 - rx];
            end
        end
    endfunction

    // =========================
    // ROUTE: define X and Y per step
    // Edit these "case" statements to define the exact route.
    // Keep the same number of entries in both functions.
    // =========================
    function automatic [5:0] wp_x;
        input [4:0] idx;
        begin
            case (idx)
                // Example: goes along the top edge left→right,
                // then down the right side, back on the bottom,
                // and up the left edge.
                5'd0:  wp_x = 6'd4;   5'd1:  wp_x = 6'd8;   5'd2:  wp_x = 6'd12;  5'd3:  wp_x = 6'd16;
                5'd4:  wp_x = 6'd20;  5'd5:  wp_x = 6'd24;  5'd6:  wp_x = 6'd28;  5'd7:  wp_x = 6'd32;
                5'd8:  wp_x = 6'd36;  5'd9:  wp_x = 6'd40;  5'd10: wp_x = 6'd44;  5'd11: wp_x = 6'd48;
                5'd12: wp_x = 6'd52;  5'd13: wp_x = 6'd56;  5'd14: wp_x = 6'd56;  5'd15: wp_x = 6'd56;
                5'd16: wp_x = 6'd52;  5'd17: wp_x = 6'd48;  5'd18: wp_x = 6'd44;  5'd19: wp_x = 6'd40;
                5'd20: wp_x = 6'd36;  5'd21: wp_x = 6'd32;  5'd22: wp_x = 6'd28;  5'd23: wp_x = 6'd24;
                5'd24: wp_x = 6'd20;  5'd25: wp_x = 6'd16;  5'd26: wp_x = 6'd12;  5'd27: wp_x = 6'd8;
                5'd28: wp_x = 6'd6;   5'd29: wp_x = 6'd5;   5'd30: wp_x = 6'd4;   5'd31: wp_x = 6'd4;
                default: wp_x = 6'd4;
            endcase
        end
    endfunction

    function automatic [5:0] wp_y;
        input [4:0] idx;
        begin
            case (idx)
                5'd0:  wp_y = 6'd4;   5'd1:  wp_y = 6'd4;   5'd2:  wp_y = 6'd4;   5'd3:  wp_y = 6'd4;
                5'd4:  wp_y = 6'd4;   5'd5:  wp_y = 6'd4;   5'd6:  wp_y = 6'd4;   5'd7:  wp_y = 6'd4;
                5'd8:  wp_y = 6'd6;   5'd9:  wp_y = 6'd10;  5'd10: wp_y = 6'd14;  5'd11: wp_y = 6'd18;
                5'd12: wp_y = 6'd22;  5'd13: wp_y = 6'd26;  5'd14: wp_y = 6'd30;  5'd15: wp_y = 6'd34;
                5'd16: wp_y = 6'd38;  5'd17: wp_y = 6'd38;  5'd18: wp_y = 6'd38;  5'd19: wp_y = 6'd38;
                5'd20: wp_y = 6'd38;  5'd21: wp_y = 6'd38;  5'd22: wp_y = 6'd38;  5'd23: wp_y = 6'd38;
                5'd24: wp_y = 6'd34;  5'd25: wp_y = 6'd30;  5'd26: wp_y = 6'd26;  5'd27: wp_y = 6'd22;
                5'd28: wp_y = 6'd16;  5'd29: wp_y = 6'd10;  5'd30: wp_y = 6'd6;   5'd31: wp_y = 6'd4;
                default: wp_y = 6'd4;
            endcase
        end
    endfunction

    // Current sprite position depending on mode
    wire [5:0] sx0 = ROUTE_MODE ? wp_x(step_idx) : MAN_X;
    wire [5:0] sy0 = ROUTE_MODE ? wp_y(step_idx) : MAN_Y;

    // Draw sprite at (sx0, sy0)
    wire spr_on = sprite8_on(x, y, sx0, sy0);

    // Sprite color (cyan). Background is black.
    assign rgb = spr_on ? 3'b011 : 3'b000;

endmodule
