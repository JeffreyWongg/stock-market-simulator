module stock_market_top (
    input CLOCK_50,
    input [3:0] KEY, // KEY[0]=Reset, KEY[1]=Buy, KEY[2]=Sell
    
    // VGA Outputs to the physical monitor
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);


    wire resetn = KEY[0];
    
    // Game variables (From Dev's logic)
    wire [5:0] current_day;
    wire [16:0] current_price;
    wire [16:0] player_cash;
    wire [16:0] player_shares;
    
    // VGA Arbitration Wires (From Jeffrey's logic)
    wire [7:0] graph_x, text_x, final_vga_x;
    wire [6:0] graph_y, text_y, final_vga_y;
    wire [2:0] graph_color, text_color, final_vga_color;
    wire graph_plot, text_plot, final_vga_plot;

    trading player_trading_logic (
        .clock(CLOCK_50),
        .resetn(resetn),
        .buy(~KEY[1]),      // DE1-SoC buttons are active-low, so we invert them
        .sell(~KEY[2]),
        .price(current_price),
        .cash(player_cash),
        .shares(player_shares)
    );

    vga_live_graph graph_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .current_day(current_day),
        .current_price(current_price[7:0]), 
        .vga_x(graph_x),
        .vga_y(graph_y),
        .vga_color(graph_color),
        .vga_plot(graph_plot)
    );

    vga_text_plotter text_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .display_value(player_cash), 
        .start_x(8'd5),    
        .start_y(7'd30),
        .trigger_draw(1'b1), // Triggers when cash changes
        .text_x(text_x),
        .text_y(text_y),
        .text_color(text_color),
        .text_plot_req(text_plot)
    );

    vga_display_controller master_arbiter (
        .clk(CLOCK_50),
        .resetn(resetn),
        .current_day(current_day),
        .graph_x(graph_x), .graph_y(graph_y), .graph_color(graph_color), .graph_plot_request(graph_plot),
        .text_x(text_x), .text_y(text_y), .text_color(text_color), .text_plot_request(text_plot),
        .vga_x(final_vga_x), .vga_y(final_vga_y), .vga_color(final_vga_color), .vga_plot(final_vga_plot)
    );

    vga_adapter VGA (
        .resetn(resetn),
        .clock(CLOCK_50),
        .colour(final_vga_color),
        .x(final_vga_x),
        .y(final_vga_y),
        .plot(final_vga_plot),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK(VGA_BLANK_N),
        .VGA_SYNC(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION = "160x120";
    defparam VGA.MONOCHROME = "FALSE";
    defparam VGA.BITS_PER_COLOUR_CHANNEL = 1;
    defparam VGA.BACKGROUND_IMAGE = "ui_layout.mif"; // Loads the static background

endmodule