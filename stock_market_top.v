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
    wire [16:0] player_cash, player_shares;
    wire [16:0] bot_cash, bot_shares;
    wire [5:0] current_day;
    wire game_over;
    wire [1:0] winner;

    gameboard main_gameboard (
        .CLOCK_50(CLOCK_50),
        .SW(SW),
        .KEY(KEY),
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

    reg [7:0] clear_x;
    reg [6:0] clear_y;
    reg clearing_graph;
    reg clear_phase;   // 0 = wipe the graph box, 1 = wipe the header progress bar

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            clear_x <= 8'd48;
            clear_y <= 7'd17;
            clear_phase <= 1'b0;
            clearing_graph <= 1'b1;
        end else if (clearing_graph) begin
            if (clear_phase == 1'b0) begin
                if (clear_x < 8'd111) begin
                    clear_x <= clear_x + 1'b1;
                end else if (clear_y < 7'd115) begin
                    clear_x <= 8'd48;
                    clear_y <= clear_y + 1'b1;
                end else begin
                    clear_phase <= 1'b1;
                    clear_x <= 8'd48;
                    clear_y <= 7'd5;
                end
            end else begin
                if (clear_x < 8'd111) begin
                    clear_x <= clear_x + 1'b1;
                end else if (clear_y < 7'd10) begin
                    clear_x <= 8'd48;
                    clear_y <= clear_y + 1'b1;
                end else begin
                    clearing_graph <= 1'b0;
                end
            end
        end
    end

    // Remember yesterday's price so the price text can be green (up) or red (down)
    reg [5:0] seen_day;
    reg [16:0] prev_price_top;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            seen_day <= 6'd0;
            prev_price_top <= 17'd0;
        end else if (current_day != seen_day) begin
            seen_day <= current_day;
            prev_price_top <= current_price;
        end
    end

    wire price_up = (current_price >= prev_price_top);

    reg [15:0] stat_timer;
    reg [2:0] stat_index;
    reg trigger_text;
    reg [16:0] active_stat_value;
    reg [2:0] active_stat_color;
    reg [7:0] active_start_x;
    reg [6:0] active_start_y;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            stat_timer <= 16'd0;
            stat_index <= 3'd0;
            trigger_text <= 1'b0;
            active_stat_value <= 17'd10000;
            active_stat_color <= 3'b011;
            active_start_x <= 8'd5;
            active_start_y <= 7'd20;
        end else if (!clearing_graph) begin 
            stat_timer <= stat_timer + 1'b1;
            
            if (stat_timer == 16'd0) begin
                if (stat_index == 3'd4) stat_index <= 3'd0;
                else stat_index <= stat_index + 1'b1;

                case (stat_index)
                    3'd0: begin active_stat_value <= player_shares; active_stat_color <= 3'b011; active_start_x <= 8'd5;   active_start_y <= 7'd35; end
                    3'd1: begin active_stat_value <= bot_cash;      active_stat_color <= 3'b101; active_start_x <= 8'd116; active_start_y <= 7'd20; end
                    3'd2: begin active_stat_value <= bot_shares;    active_stat_color <= 3'b101; active_start_x <= 8'd116; active_start_y <= 7'd35; end
                    3'd3: begin
                        active_stat_value <= current_price;
                        if (price_up) active_stat_color <= 3'b010;
                        else active_stat_color <= 3'b100;
                        active_start_x <= 8'd60; active_start_y <= 7'd17;
                    end
                    3'd4: begin active_stat_value <= player_cash;   active_stat_color <= 3'b011; active_start_x <= 8'd5;   active_start_y <= 7'd20; end
                    default: begin active_stat_value <= player_cash; active_stat_color <= 3'b011; active_start_x <= 8'd5;  active_start_y <= 7'd20; end
                endcase
            end

            if (stat_timer == 16'd10) trigger_text <= 1'b1;
            else trigger_text <= 1'b0;
        end
    end

    wire [7:0] graph_x, text_x, arbiter_vga_x;
    wire [6:0] graph_y, text_y, arbiter_vga_y;
    wire [2:0] graph_color, text_color, arbiter_vga_color;
    wire graph_plot, text_plot, arbiter_vga_plot;

    vga_live_graph graph_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .enable(!clearing_graph),
        .current_day(current_day),
        .current_price(current_price[7:0]), 
        .player_shares(player_shares),
        .bot_shares(bot_shares),
        .vga_x(graph_x),
        .vga_y(graph_y),
        .vga_color(graph_color),
        .vga_plot(graph_plot)
    );

    vga_text_plotter text_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .display_value(active_stat_value), 
        .start_x(active_start_x),    
        .start_y(active_start_y),
        .trigger_draw(trigger_text), 
        .text_fg(active_stat_color),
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

    wire [7:0] win_x;
    wire [6:0] win_y;
    wire [2:0] win_color;
    wire win_plot;

    vga_winner_screen win_engine (
        .clk(CLOCK_50),
        .resetn(resetn),
        .game_over(game_over),
        .winner(winner),
        .vga_x(win_x),
        .vga_y(win_y),
        .vga_color(win_color),
        .plot_req(win_plot)
    );

    wire [7:0] final_vga_x     = clearing_graph ? clear_x : (win_plot ? win_x     : arbiter_vga_x);
    wire [6:0] final_vga_y     = clearing_graph ? clear_y : (win_plot ? win_y     : arbiter_vga_y);
    wire [2:0] final_vga_color = clearing_graph ? 3'b000  : (win_plot ? win_color : arbiter_vga_color); 
    wire       final_vga_plot  = clearing_graph ? 1'b1    : (win_plot ? win_plot  : arbiter_vga_plot);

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
    defparam VGA.COLOR_DEPTH = 3;
    defparam VGA.BACKGROUND_IMAGE = "ui_layout.mif"; 

endmodule