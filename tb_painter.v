`timescale 1ns / 1ns

module tb_painter;
    reg clk;
    reg resetn;
    wire [7:0] vga_x;
    wire [6:0] vga_y;
    wire [2:0] vga_color;
    wire vga_plot;

    // Plug in your sub-module
    vga UUT (
        .clk(clk),
        .resetn(resetn),
        .vga_x(vga_x),
        .vga_y(vga_y),
        .vga_color(vga_color),
        .vga_plot(vga_plot)
    );

    // Generate a simulated 50 MHz clock (toggles every 10 nanoseconds)
    always #10 clk = ~clk;

    initial begin
        // Start with the reset button held down (0)
        clk = 0;
        resetn = 0;

        // Wait 50 nanoseconds, then release the reset button (1)
        #50 resetn = 1;

        // Let the simulation run for 4000 nanoseconds to watch the counters work
        #4000;
        
        // Stop the simulation
        $stop;
    end
endmodule