module vga_live_graph (
    input clk,
    input resetn,
    input enable,                  // low while the top level is wiping the graph area
    input [5:0] current_day,
    input [7:0] current_price,
    input [16:0] player_shares,    // used to detect player buys and sells
    input [16:0] bot_shares,       // used to detect bot buys and sells
    output reg [7:0] vga_x,
    output reg [6:0] vga_y,
    output reg [2:0] vga_color,
    output reg vga_plot
);

    // Colors (R G B): 3'b010 green, 3'b100 red, 3'b110 yellow, 3'b011 cyan, 3'b101 magenta, 3'b111 white
    localparam S_IDLE  = 3'd0;
    localparam S_WAIT  = 3'd1;
    localparam S_START = 3'd2;
    localparam S_DRAW  = 3'd3;
    localparam S_HDR   = 3'd4;

    reg [2:0] state;
    reg [5:0] last_day;

    // Bar for the current day (drawn from the price line down to the bottom of the graph box)
    reg [7:0] bar_x;
    reg [6:0] bar_y;
    reg [2:0] bar_color;
    reg [6:0] cur_top_y;
    reg [7:0] prev_price;

    // Progress bar in the header cell above the graph (1 column per day, rows 5 to 10)
    reg [6:0] hdr_row;

    // Trade markers waiting to be drawn
    reg pend_player_buy, pend_player_sell, pend_bot_buy, pend_bot_sell;
    reg [16:0] prev_player_shares, prev_bot_shares;

    // Price 150 to 178 is stretched to a bar height of 0 to 84 pixels: (price - 150) * 3
    wire [7:0] raw_diff = current_price - 8'd150;
    wire [7:0] diff = (current_price < 8'd150) ? 8'd0 : ((raw_diff > 8'd28) ? 8'd28 : raw_diff);
    wire [7:0] height = diff + diff + diff;
    wire [6:0] top_y = 7'd115 - height[6:0];

    // Markers sit above the bar: player 3 pixels up, bot 6 pixels up
    wire [6:0] player_mark_y = cur_top_y - 7'd3;
    wire [6:0] bot_mark_y    = cur_top_y - 7'd6;

    always @(posedge clk) begin
        if (!resetn) begin
            state <= S_IDLE;
            vga_x <= 8'd0;
            vga_y <= 7'd0;
            vga_color <= 3'b000;
            vga_plot <= 1'b0;
            last_day <= 6'd63;
            bar_x <= 8'd48;
            bar_y <= 7'd115;
            bar_color <= 3'b010;
            cur_top_y <= 7'd115;
            prev_price <= 8'd0;
            hdr_row <= 7'd5;
            pend_player_buy <= 1'b0;
            pend_player_sell <= 1'b0;
            pend_bot_buy <= 1'b0;
            pend_bot_sell <= 1'b0;
            prev_player_shares <= 17'd0;
            prev_bot_shares <= 17'd0;
        end else begin
            vga_plot <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (enable && current_day != last_day) begin
                        last_day <= current_day;
                        state <= S_WAIT;
                    end
                    else if (enable && pend_player_buy) begin
                        vga_x <= bar_x; vga_y <= player_mark_y; vga_color <= 3'b011; vga_plot <= 1'b1;
                        pend_player_buy <= 1'b0;
                    end
                    else if (enable && pend_player_sell) begin
                        vga_x <= bar_x; vga_y <= player_mark_y; vga_color <= 3'b110; vga_plot <= 1'b1;
                        pend_player_sell <= 1'b0;
                    end
                    else if (enable && pend_bot_buy) begin
                        vga_x <= bar_x; vga_y <= bot_mark_y; vga_color <= 3'b101; vga_plot <= 1'b1;
                        pend_bot_buy <= 1'b0;
                    end
                    else if (enable && pend_bot_sell) begin
                        vga_x <= bar_x; vga_y <= bot_mark_y; vga_color <= 3'b111; vga_plot <= 1'b1;
                        pend_bot_sell <= 1'b0;
                    end
                end

                // The price register updates a clock after the day does, so wait for it
                S_WAIT: begin
                    state <= S_START;
                end

                S_START: begin
                    bar_x <= 8'd48 + {2'b00, last_day};
                    bar_y <= top_y;
                    cur_top_y <= top_y;
                    if (current_price >= prev_price) bar_color <= 3'b010;  // price rose or stayed: green
                    else bar_color <= 3'b100;                              // price fell: red
                    prev_price <= current_price;
                    state <= S_DRAW;
                end

                S_DRAW: begin
                    vga_x <= bar_x;
                    vga_y <= bar_y;
                    vga_color <= bar_color;
                    vga_plot <= 1'b1;
                    if (bar_y == 7'd115) begin
                        hdr_row <= 7'd5;
                        state <= S_HDR;
                    end else begin
                        bar_y <= bar_y + 1'b1;
                    end
                end

                S_HDR: begin
                    vga_x <= bar_x;
                    vga_y <= hdr_row;
                    vga_color <= 3'b110;
                    vga_plot <= 1'b1;
                    if (hdr_row == 7'd10) begin
                        state <= S_IDLE;
                    end else begin
                        hdr_row <= hdr_row + 1'b1;
                    end
                end

                default: state <= S_IDLE;
            endcase

            // A change in share count means a trade really happened (rejected presses do nothing)
            prev_player_shares <= player_shares;
            prev_bot_shares <= bot_shares;
            if (player_shares > prev_player_shares) pend_player_buy <= 1'b1;
            if (player_shares < prev_player_shares) pend_player_sell <= 1'b1;
            if (bot_shares > prev_bot_shares) pend_bot_buy <= 1'b1;
            if (bot_shares < prev_bot_shares) pend_bot_sell <= 1'b1;
        end
    end
endmodule
