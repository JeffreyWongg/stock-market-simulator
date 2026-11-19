module vga_top ( // top-level module actually talks to the board
    input CLOCK_50,
    input [0:0] KEY, // KEY[0] is reset
    output [7:0] VGA_R, VGA_G, VGA_B, 
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
    // horizontal sync, vertical sync, _N active low, 
);

    wire [7:0] x_wire;
    wire [6:0] y_wire;
    wire [2:0] color_wire;
    wire plot_wire;

    // sub-module to make background black
    vga painter_inst (
        .clk(CLOCK_50),
        .resetn(KEY[0]),
        .vga_x(x_wire),
        .vga_y(y_wire),
        .vga_color(color_wire),
        .vga_plot(plot_wire)
    );

    // given code:
    vga_adapter VGA (
        .resetn(KEY[0]),
        .clock(CLOCK_50),
        .colour(color_wire),
        .x(x_wire),
        .y(y_wire),
        .plot(plot_wire),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .VGA_HS(VGA_HS),
        .VGA_VS(VGA_VS),
        .VGA_BLANK(VGA_BLANK_N),
        .VGA_SYNC(VGA_SYNC_N),
        .VGA_CLK(VGA_CLK)
    );

    // defparam is paramter overriding
    defparam VGA.RESOLUTION = "160x120"; // force to be 160 x 120
    defparam VGA.MONOCHROME = "FALSE"; // 
    defparam VGA.BITS_PER_COLOUR_CHANNEL = 1;
    defparam VGA.BACKGROUND_IMAGE = "black.mif";

endmodule