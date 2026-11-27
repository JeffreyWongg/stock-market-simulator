module stock_market_top (
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY, 
    output [9:0] LEDR,
    
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);

    wire resetn = KEY[0];
    
    wire [16:0] current_price;
    wire [16:0] current_cash;
    wire [5:0] current_day;

    gameboard main_gameboard (
        .CLOCK_50(CLOCK_50),
        .SW(SW),
        .KEY(KEY),
        .LEDR(LEDR),
        .price_out(current_price),
        .playerCash_out(current_cash),
        .current_day_out(current_day)
    );

    reg [16:0] last_cash;
    reg trigger_text;
    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            last_cash <= 17'd0;
            trigger_text <= 1'b1;
        end else begin
            last_cash <= current_cash;
            trigger_text <= (current_cash != last_cash); 
        end
    end

    wire [7:0] graph_x, text_x, final_vga_x;
    wire [6:0] graph_y, text_y, final_vga_y;
    wire [2:0] graph_color, text_color, final_vga_color;
    wire graph_plot, text_plot, final_vga_plot;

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
        .display_value(current_cash), 
        .start_x(8'd5),    
        .start_y(7'd30),
        .trigger_draw(trigger_text), 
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
        .color(final_vga_color),
        .x(final_vga_x),
        .y(final_vga_y),
        .write(final_vga_plot),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION = "160x120";
    defparam VGA.BACKGROUND_IMAGE = "ui_layout.mif"; 

endmodule