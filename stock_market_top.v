// BOTH

module stock_market_top (
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY,
    output [9:0] LEDR,

    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK,

    inout PS2_CLK, PS2_DAT
);

    wire resetn;
    wire [9:0] trade_qty;
    wire kb_buy, kb_sell;
    wire [16:0] current_price;
    wire [16:0] player_cash, player_shares;
    wire [16:0] bot_cash, bot_shares;
    wire [5:0] current_day;
    wire game_over;
    wire [1:0] winner;

    keyboard_input keyboard (
        .CLOCK_50(CLOCK_50),
        .hard_resetn(KEY[0]),
        .SW(SW),
        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),
        .kb_buy(kb_buy),
        .kb_sell(kb_sell),
        .resetn(resetn),
        .trade_qty(trade_qty)
    );

    gameboard main_gameboard (
        .CLOCK_50(CLOCK_50),
        .resetn(resetn),
        .KEY(KEY),
        .kb_buy(kb_buy),
        .kb_sell(kb_sell),
        .trade_quantity(trade_qty),
        .LEDR(LEDR),
        .price_out(current_price),
        .playerCash_out(player_cash),
        .playerShares_out(player_shares),
        .botCash_out(bot_cash),
        .botShares_out(bot_shares),
        .current_day_out(current_day),
        .game_over_out(game_over),
        .winner_out(winner)
    );

    wire [7:0] graph_x, text_x, arbiter_vga_x;
    wire [6:0] graph_y, text_y, arbiter_vga_y;
    wire [2:0] graph_color, text_color, arbiter_vga_color;
    wire graph_plot, text_plot, arbiter_vga_plot;
    wire clearing, price_up;
    wire [1:0] last_player_trade, last_bot_trade;

    vga_live_graph graph_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .current_day(current_day),
        .current_price(current_price[7:0]),
        .player_shares(player_shares),
        .bot_shares(bot_shares),
        .vga_x(graph_x),
        .vga_y(graph_y),
        .vga_color(graph_color),
        .vga_plot(graph_plot),
        .clearing(clearing),
        .price_up(price_up),
        .last_player_trade(last_player_trade),
        .last_bot_trade(last_bot_trade)
    );

    vga_text_plotter text_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .clearing(clearing),
        .player_cash(player_cash),
        .player_shares(player_shares),
        .bot_cash(bot_cash),
        .bot_shares(bot_shares),
        .current_price(current_price),
        .trade_qty(trade_qty),
        .price_up(price_up),
        .last_player_trade(last_player_trade),
        .last_bot_trade(last_bot_trade),
        .game_over(game_over),
        .winner(winner),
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
        .vga_x(arbiter_vga_x), .vga_y(arbiter_vga_y), .vga_color(arbiter_vga_color), .vga_plot(arbiter_vga_plot)
    );

    vga_adapter VGA (
        .resetn(resetn),
        .clock(CLOCK_50),
        .color(arbiter_vga_color),
        .x(arbiter_vga_x),
        .y(arbiter_vga_y),
        .write(arbiter_vga_plot),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK)
    );
    defparam VGA.RESOLUTION = "160x120";
    defparam VGA.COLOR_DEPTH = 3;
    defparam VGA.BACKGROUND_IMAGE = "ui_layout.mif";

endmodule
