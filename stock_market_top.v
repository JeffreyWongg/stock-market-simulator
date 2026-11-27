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
        .current_day_out(current_day)
    );

    // =========================================================
    // ROUND-ROBIN STAT MULTIPLEXER (Draws all 5 numbers cleanly)
    // =========================================================
    // Cycles every 65,536 clocks (~1.3ms) so text_plotter has plenty
    // of time to finish drawing 5 digits (~400 clocks), while leaving
    // 99% of clock cycles open for the live graph!
    reg [15:0] stat_timer;
    reg [2:0] stat_index;
    reg trigger_text;
    reg [16:0] active_stat_value;
    reg [7:0] active_start_x;
    reg [6:0] active_start_y;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            stat_timer <= 16'd0;
            stat_index <= 3'd0;
            trigger_text <= 1'b0;
        end else begin
            stat_timer <= stat_timer + 1'b1;
            
            // Advance to the next stat at timer == 0
            if (stat_timer == 16'd0) begin
                if (stat_index == 3'd4)
                    stat_index <= 3'd0;
                else
                    stat_index <= stat_index + 1'b1;
            end

            // Pulse trigger_text after active_stat_value & coordinates settle
            // Avoid pulsing on the exact cycle current_day changes so graph_plot isn't blocked
            if (stat_timer == 16'd10)
                trigger_text <= 1'b1;
            else
                trigger_text <= 1'b0;
        end
    end

    // Screen coordinates for each of the 5 numbers:
    // (Adjust start_x and start_y to line up with your ui_layout.mif boxes)
    always @(*) begin
        case (stat_index)
            3'd0: begin // 1. Player Cash (Top-Left Box)
                active_stat_value = player_cash;
                active_start_x    = 8'd5;
                active_start_y    = 7'd20;
            end
            3'd1: begin // 2. Player Shares (Below Player Cash)
                active_stat_value = player_shares;
                active_start_x    = 8'd5;
                active_start_y    = 7'd35;
            end
            3'd2: begin // 3. Bot Cash (Middle-Left Box)
                active_stat_value = bot_cash;
                active_start_x    = 8'd5;
                active_start_y    = 7'd65;
            end
            3'd3: begin // 4. Bot Shares (Below Bot Cash)
                active_stat_value = bot_shares;
                active_start_x    = 8'd5;
                active_start_y    = 7'd80;
            end
            3'd4: begin // 5. Current Stock Price (Bottom-Left or Header)
                active_stat_value = current_price;
                active_start_x    = 8'd5;
                active_start_y    = 7'd105;
            end
            default: begin
                active_stat_value = player_cash;
                active_start_x    = 8'd5;
                active_start_y    = 7'd20;
            end
        endcase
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
        .display_value(active_stat_value), 
        .start_x(active_start_x),    
        .start_y(active_start_y),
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