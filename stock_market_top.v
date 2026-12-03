module stock_market_top (
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY,
    output [9:0] LEDR,

    output [7:0] VGA_R, VGA_G, VGA_B,
    output VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK,

    inout PS2_CLK, PS2_DAT
);

    // ================= Keyboard (PS/2) =================
    // Enter = buy, Backspace = sell, Esc = reset, 0-9 = type share count, Space = clear count
    wire [7:0] kb_data;
    wire kb_data_en;

    PS2_Controller PS2 (
        .CLOCK_50(CLOCK_50),
        .reset(~KEY[0]),
        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),
        .the_command(8'h00),
        .send_command(1'b0),
        .command_was_sent(),
        .error_communication_timed_out(),
        .received_data(kb_data),
        .received_data_en(kb_data_en)
    );

    // Turn the key code into a digit (only the top-row number keys)
    reg key_is_digit;
    reg [3:0] key_digit;
    always @(*) begin
        key_is_digit = 1'b1;
        case (kb_data)
            8'h45: key_digit = 4'd0;
            8'h16: key_digit = 4'd1;
            8'h1E: key_digit = 4'd2;
            8'h26: key_digit = 4'd3;
            8'h25: key_digit = 4'd4;
            8'h2E: key_digit = 4'd5;
            8'h36: key_digit = 4'd6;
            8'h3D: key_digit = 4'd7;
            8'h3E: key_digit = 4'd8;
            8'h46: key_digit = 4'd9;
            default: begin key_digit = 4'd0; key_is_digit = 1'b0; end
        endcase
    end

    reg break_next;        // the next code is a key release (it came after F0)
    reg ext_next;          // the next code belongs to an extended key (it came after E0), ignored
    reg [7:0] held_code;   // key currently held down, so holding a key only counts once
    reg kb_buy, kb_sell;   // one clock pulses
    reg [3:0] esc_cnt;     // keeps the reset active for a few clocks after Esc
    reg [9:0] kb_qty;      // typed share count (0 to 999)

    wire [13:0] next_qty = {kb_qty, 3'b000} + {kb_qty, 1'b0} + key_digit;   // kb_qty * 10 + digit

    always @(posedge CLOCK_50) begin
        kb_buy <= 1'b0;
        kb_sell <= 1'b0;
        if (esc_cnt != 4'd0) esc_cnt <= esc_cnt - 1'b1;

        if (!KEY[0]) begin
            break_next <= 1'b0;
            ext_next <= 1'b0;
            held_code <= 8'd0;
            kb_qty <= 10'd0;
            esc_cnt <= 4'd0;
        end else if (kb_data_en) begin
            if (kb_data == 8'hF0) break_next <= 1'b1;
            else if (kb_data == 8'hE0) ext_next <= 1'b1;
            else if (break_next) begin
                break_next <= 1'b0;
                ext_next <= 1'b0;
                held_code <= 8'd0;
            end
            else if (ext_next) ext_next <= 1'b0;
            else if (kb_data != held_code) begin
                held_code <= kb_data;
                if (kb_data == 8'h5A) kb_buy <= 1'b1;                  // Enter
                else if (kb_data == 8'h66) kb_sell <= 1'b1;            // Backspace
                else if (kb_data == 8'h76) begin                       // Esc
                    esc_cnt <= 4'd15;
                    kb_qty <= 10'd0;
                end
                else if (kb_data == 8'h29) kb_qty <= 10'd0;            // Space
                else if (key_is_digit && kb_qty < 10'd100) kb_qty <= next_qty[9:0];
            end
        end
    end

    wire kb_reset = (esc_cnt != 4'd0);
    wire resetn = KEY[0] & ~kb_reset;

    // The game sees the keyboard as extra button presses (KEY1 = buy, KEY2 = sell, active low)
    wire [3:0] game_key = {KEY[3], KEY[2] & ~kb_sell, KEY[1] & ~kb_buy, resetn};
    // Typed count wins; if nothing has been typed the switches are used
    wire [9:0] trade_sw = (kb_qty != 10'd0) ? kb_qty : SW[9:0];

    wire [16:0] current_price;
    wire [16:0] player_cash, player_shares;
    wire [16:0] bot_cash, bot_shares;
    wire [5:0] current_day;
    wire game_over;
    wire [1:0] winner;

    gameboard main_gameboard (
        .CLOCK_50(CLOCK_50),
        .SW(trade_sw),
        .KEY(game_key),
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

    // Wipes the graph box and the header progress bar after every reset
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

    // Remember each side's last trade: 0 = none, 1 = bought, 2 = sold
    reg [16:0] prev_player_shares, prev_bot_shares;
    reg [1:0] last_player_trade, last_bot_trade;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            prev_player_shares <= 17'd0;
            prev_bot_shares <= 17'd0;
            last_player_trade <= 2'd0;
            last_bot_trade <= 2'd0;
        end else begin
            prev_player_shares <= player_shares;
            prev_bot_shares <= bot_shares;
            if (player_shares > prev_player_shares) last_player_trade <= 2'd1;
            else if (player_shares < prev_player_shares) last_player_trade <= 2'd2;
            if (bot_shares > prev_bot_shares) last_bot_trade <= 2'd1;
            else if (bot_shares < prev_bot_shares) last_bot_trade <= 2'd2;
        end
    end

    // Word ids understood by vga_text_plotter (0 = draw a number)
    localparam [3:0] L_NUM    = 4'd0;
    localparam [3:0] L_PLAYER = 4'd1;
    localparam [3:0] L_BOT    = 4'd2;
    localparam [3:0] L_CASH   = 4'd3;
    localparam [3:0] L_SHARES = 4'd4;
    localparam [3:0] L_PRICE  = 4'd5;
    localparam [3:0] L_LAST   = 4'd6;
    localparam [3:0] L_BOUGHT = 4'd7;
    localparam [3:0] L_SOLD   = 4'd8;
    localparam [3:0] L_NONE   = 4'd9;
    localparam [3:0] L_DOTS   = 4'd10;
    localparam [3:0] L_BUY    = 4'd11;
    localparam [3:0] L_SELL   = 4'd12;
    localparam [3:0] L_CROWN  = 4'd13;
    localparam [3:0] L_BLANK  = 4'd14;
    localparam [3:0] L_COUNT  = 4'd15;

    // Colors (R G B)
    localparam [2:0] WHITE   = 3'b111;
    localparam [2:0] CYAN    = 3'b011;
    localparam [2:0] YELLOW  = 3'b110;
    localparam [2:0] MAGENTA = 3'b101;
    localparam [2:0] GREEN   = 3'b010;
    localparam [2:0] RED     = 3'b100;

    // Text for the "last trade" lines: same colors as the dots on the graph
    wire [3:0] player_trade_word = (last_player_trade == 2'd1) ? L_BOUGHT : ((last_player_trade == 2'd2) ? L_SOLD : L_NONE);
    wire [2:0] player_trade_color = (last_player_trade == 2'd1) ? CYAN : ((last_player_trade == 2'd2) ? YELLOW : WHITE);
    wire [3:0] bot_trade_word = (last_bot_trade == 2'd1) ? L_BOUGHT : ((last_bot_trade == 2'd2) ? L_SOLD : L_NONE);
    wire [2:0] bot_trade_color = (last_bot_trade == 2'd1) ? MAGENTA : WHITE;

    // Crown shows on the winner's side (both sides on a tie)
    wire player_crown = game_over && (winner == 2'd1 || winner == 2'd3);
    wire bot_crown    = game_over && (winner == 2'd2 || winner == 2'd3);

    // Text scheduler: every 4096 clocks one item (a number or a word) is drawn, cycling through all 26
    reg [11:0] stat_timer;
    reg [4:0] stat_index;
    reg trigger_text;
    reg [16:0] active_stat_value;
    reg [3:0] active_label;
    reg [2:0] active_stat_color;
    reg [7:0] active_start_x;
    reg [6:0] active_start_y;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            stat_timer <= 12'd0;
            stat_index <= 5'd0;
            trigger_text <= 1'b0;
            active_stat_value <= 17'd0;
            active_label <= L_BLANK;
            active_stat_color <= WHITE;
            active_start_x <= 8'd4;
            active_start_y <= 7'd19;
        end else if (!clearing_graph) begin
            stat_timer <= stat_timer + 1'b1;

            if (stat_timer == 12'd0) begin
                if (stat_index == 5'd25) stat_index <= 5'd0;
                else stat_index <= stat_index + 1'b1;

                case (stat_index)
                    // ---- Player side (left) ----
                    5'd0:  begin active_label <= L_PLAYER; active_stat_color <= CYAN;   active_start_x <= 8'd4;   active_start_y <= 7'd19; end
                    5'd1:  begin active_label <= L_CASH;   active_stat_color <= WHITE;  active_start_x <= 8'd4;   active_start_y <= 7'd28; end
                    5'd2:  begin active_label <= L_NUM; active_stat_value <= player_cash;   active_stat_color <= CYAN; active_start_x <= 8'd4; active_start_y <= 7'd35; end
                    5'd3:  begin active_label <= L_SHARES; active_stat_color <= WHITE;  active_start_x <= 8'd4;   active_start_y <= 7'd45; end
                    5'd4:  begin active_label <= L_NUM; active_stat_value <= player_shares; active_stat_color <= CYAN; active_start_x <= 8'd4; active_start_y <= 7'd52; end
                    5'd5:  begin active_label <= L_LAST;   active_stat_color <= WHITE;  active_start_x <= 8'd4;   active_start_y <= 7'd63; end
                    5'd6:  begin active_label <= player_trade_word; active_stat_color <= player_trade_color; active_start_x <= 8'd4; active_start_y <= 7'd70; end
                    5'd7:  begin active_label <= L_DOTS;   active_stat_color <= WHITE;  active_start_x <= 8'd4;   active_start_y <= 7'd84; end
                    5'd8:  begin active_label <= L_BUY;    active_stat_color <= CYAN;   active_start_x <= 8'd4;   active_start_y <= 7'd91; end
                    5'd9:  begin active_label <= L_SELL;   active_stat_color <= YELLOW; active_start_x <= 8'd4;   active_start_y <= 7'd98; end
                    5'd10: begin active_label <= player_crown ? L_CROWN : L_BLANK; active_stat_color <= YELLOW; active_start_x <= 8'd34; active_start_y <= 7'd19; end

                    // ---- Bot side (right) ----
                    5'd11: begin active_label <= L_BOT;    active_stat_color <= MAGENTA; active_start_x <= 8'd116; active_start_y <= 7'd19; end
                    5'd12: begin active_label <= L_CASH;   active_stat_color <= WHITE;   active_start_x <= 8'd116; active_start_y <= 7'd28; end
                    5'd13: begin active_label <= L_NUM; active_stat_value <= bot_cash;   active_stat_color <= MAGENTA; active_start_x <= 8'd116; active_start_y <= 7'd35; end
                    5'd14: begin active_label <= L_SHARES; active_stat_color <= WHITE;   active_start_x <= 8'd116; active_start_y <= 7'd45; end
                    5'd15: begin active_label <= L_NUM; active_stat_value <= bot_shares; active_stat_color <= MAGENTA; active_start_x <= 8'd116; active_start_y <= 7'd52; end
                    5'd16: begin active_label <= L_LAST;   active_stat_color <= WHITE;   active_start_x <= 8'd116; active_start_y <= 7'd63; end
                    5'd17: begin active_label <= bot_trade_word; active_stat_color <= bot_trade_color; active_start_x <= 8'd116; active_start_y <= 7'd70; end
                    5'd18: begin active_label <= L_DOTS;   active_stat_color <= WHITE;   active_start_x <= 8'd116; active_start_y <= 7'd84; end
                    5'd19: begin active_label <= L_BUY;    active_stat_color <= MAGENTA; active_start_x <= 8'd116; active_start_y <= 7'd91; end
                    5'd20: begin active_label <= L_SELL;   active_stat_color <= WHITE;   active_start_x <= 8'd116; active_start_y <= 7'd98; end
                    5'd21: begin active_label <= bot_crown ? L_CROWN : L_BLANK; active_stat_color <= YELLOW; active_start_x <= 8'd146; active_start_y <= 7'd19; end

                    // ---- Stock price (top of the graph box) ----
                    5'd22: begin active_label <= L_PRICE;  active_stat_color <= WHITE;   active_start_x <= 8'd56;  active_start_y <= 7'd17; end
                    5'd23: begin
                        active_label <= L_NUM;
                        active_stat_value <= current_price;
                        if (price_up) active_stat_color <= GREEN;
                        else active_stat_color <= RED;
                        active_start_x <= 8'd86;
                        active_start_y <= 7'd17;
                    end

                    // ---- Number of shares per buy or sell (bottom of the player side) ----
                    5'd24: begin active_label <= L_COUNT; active_stat_color <= WHITE; active_start_x <= 8'd4; active_start_y <= 7'd106; end
                    default: begin active_label <= L_NUM; active_stat_value <= {7'd0, trade_sw}; active_stat_color <= CYAN; active_start_x <= 8'd4; active_start_y <= 7'd113; end
                endcase
            end

            if (stat_timer == 12'd10) trigger_text <= 1'b1;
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
        .label_id(active_label),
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

    wire [7:0] final_vga_x     = clearing_graph ? clear_x : arbiter_vga_x;
    wire [6:0] final_vga_y     = clearing_graph ? clear_y : arbiter_vga_y;
    wire [2:0] final_vga_color = clearing_graph ? 3'b000  : arbiter_vga_color;
    wire       final_vga_plot  = clearing_graph ? 1'b1    : arbiter_vga_plot;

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
