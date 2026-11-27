module stock_market_top (
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY, 
    output [9:0] LEDR,
    
    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK
);

    wire resetn = KEY[0];
    wire [16:0] price = {11'd0, SW[9:4]}; 
    
    wire [16:0] playerCash, playerShares;
    wire [16:0] botCash, botShares;
    wire game_over;
    wire [1:0] winner;

    reg buy1, buy2, oldBuy;
    reg sell1, sell2, oldSell;
    reg end1, end2;
    reg buy, sell;

    always @(posedge CLOCK_50) begin
        if(!resetn) begin
            buy1<=0; buy2<=0; oldBuy<=0;
            sell1<=0; sell2<=0; oldSell<=0;
            end1<=0; end2<=0;
        end else begin
            buy1<=SW[1]; buy2<=buy1; oldBuy<=buy2;
            sell1<=SW[2]; sell2<=sell1; oldSell<=sell2;
            end1<=SW[3]; end2<=end1;
        end
    end

    always @(*) begin
        buy=0; sell=0;
        if(buy2 && !oldBuy) buy = 1;
        if(sell2 && !oldSell) sell = 1;
    end

    reg [5:0] current_day;
    reg last_key3;
    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            current_day <= 0;
            last_key3 <= 1;
        end else begin
            last_key3 <= KEY[3];
            if (last_key3 && !KEY[3]) 
                current_day <= current_day + 1;
        end
    end

    game core_game (
        .clock(CLOCK_50),
        .resetn(resetn),
        .end_game(end2),
        .player_buy(buy),
        .player_sell(sell),
        .price(price),
        .playerCash(playerCash),
        .playerShares(playerShares),
        .botCash(botCash),
        .botShares(botShares),
        .game_over(game_over),
        .winner(winner)
    );

    assign LEDR[0] = game_over;
    assign LEDR[1] = (winner == 1);
    assign LEDR[2] = (winner == 2);
    assign LEDR[3] = (winner == 3);
    assign LEDR[6:4] = playerShares[2:0];
    assign LEDR[9:7] = botShares[2:0];

    wire [7:0] graph_x, text_x, final_vga_x;
    wire [6:0] graph_y, text_y, final_vga_y;
    wire [2:0] graph_color, text_color, final_vga_color;
    wire graph_plot, text_plot, final_vga_plot;

    vga_live_graph graph_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .current_day(current_day),
        .current_price(price[7:0]), 
        .vga_x(graph_x),
        .vga_y(graph_y),
        .vga_color(graph_color),
        .vga_plot(graph_plot)
    );

    vga_text_plotter text_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .display_value(playerCash), 
        .start_x(8'd5),    
        .start_y(7'd30),
        .trigger_draw(1'b1), 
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
    defparam VGA.BACKGROUND_IMAGE = "ui_layout.mif"; 

endmodule