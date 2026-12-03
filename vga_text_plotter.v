// JEFFREY

module vga_text_plotter (
    input clk,
    input resetn,
    input clearing,

    input [16:0] player_cash,
    input [16:0] player_shares,
    input [16:0] bot_cash,
    input [16:0] bot_shares,
    input [16:0] current_price,
    input [9:0] trade_qty,
    input price_up,
    input [1:0] last_player_trade,
    input [1:0] last_bot_trade,
    input game_over,
    input [1:0] winner,

    output reg [7:0] text_x,
    output reg [6:0] text_y,
    output reg [2:0] text_color,
    output reg text_plot_req,
    output reg draw_done
);

    // label_id 0 draws display_value as a number, anything else draws a word
    reg [16:0] display_value;
    reg [3:0] label_id;
    reg [7:0] start_x;
    reg [6:0] start_y;
    reg trigger_draw;
    reg [2:0] text_fg;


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


    localparam [2:0] WHITE   = 3'b111;
    localparam [2:0] CYAN    = 3'b011;
    localparam [2:0] YELLOW  = 3'b110;
    localparam [2:0] MAGENTA = 3'b101;
    localparam [2:0] GREEN   = 3'b010;
    localparam [2:0] RED     = 3'b100;


    wire [3:0] player_trade_word = (last_player_trade == 2'd1) ? L_BOUGHT : ((last_player_trade == 2'd2) ? L_SOLD : L_NONE);
    wire [2:0] player_trade_color = (last_player_trade == 2'd1) ? CYAN : ((last_player_trade == 2'd2) ? YELLOW : WHITE);
    wire [3:0] bot_trade_word = (last_bot_trade == 2'd1) ? L_BOUGHT : ((last_bot_trade == 2'd2) ? L_SOLD : L_NONE);
    wire [2:0] bot_trade_color = (last_bot_trade == 2'd1) ? MAGENTA : WHITE;


    wire player_crown = game_over && (winner == 2'd1 || winner == 2'd3);
    wire bot_crown    = game_over && (winner == 2'd2 || winner == 2'd3);


    // draws one item every 4096 clocks and loops through all 26
    reg [11:0] stat_timer;
    reg [4:0] stat_index;


    always @(posedge clk)
    begin
        if (!resetn)
        begin
            stat_timer <= 12'd0;
            stat_index <= 5'd0;
            trigger_draw <= 1'b0;
            display_value <= 17'd0;
            label_id <= L_BLANK;
            text_fg <= WHITE;
            start_x <= 8'd4;
            start_y <= 7'd19;
        end

        else if (!clearing)
        begin
            stat_timer <= stat_timer + 1'b1;

            if (stat_timer == 12'd0)
            begin

                if (stat_index == 5'd25)
                begin
                    stat_index <= 5'd0;
                end

                else
                begin
                    stat_index <= stat_index + 1'b1;
                end


                case (stat_index)

                    5'd0:
                    begin
                        label_id <= L_PLAYER;
                        text_fg <= CYAN;
                        start_x <= 8'd4;
                        start_y <= 7'd19;
                    end

                    5'd1:
                    begin
                        label_id <= L_CASH;
                        text_fg <= WHITE;
                        start_x <= 8'd4;
                        start_y <= 7'd28;
                    end

                    5'd2:
                    begin
                        label_id <= L_NUM;
                        display_value <= player_cash;
                        text_fg <= CYAN;
                        start_x <= 8'd4;
                        start_y <= 7'd35;
                    end

                    5'd3:
                    begin
                        label_id <= L_SHARES;
                        text_fg <= WHITE;
                        start_x <= 8'd4;
                        start_y <= 7'd45;
                    end

                    5'd4:
                    begin
                        label_id <= L_NUM;
                        display_value <= player_shares;
                        text_fg <= CYAN;
                        start_x <= 8'd4;
                        start_y <= 7'd52;
                    end

                    5'd5:
                    begin
                        label_id <= L_LAST;
                        text_fg <= WHITE;
                        start_x <= 8'd4;
                        start_y <= 7'd63;
                    end

                    5'd6:
                    begin
                        label_id <= player_trade_word;
                        text_fg <= player_trade_color;
                        start_x <= 8'd4;
                        start_y <= 7'd70;
                    end

                    5'd7:
                    begin
                        label_id <= L_DOTS;
                        text_fg <= WHITE;
                        start_x <= 8'd4;
                        start_y <= 7'd84;
                    end

                    5'd8:
                    begin
                        label_id <= L_BUY;
                        text_fg <= CYAN;
                        start_x <= 8'd4;
                        start_y <= 7'd91;
                    end

                    5'd9:
                    begin
                        label_id <= L_SELL;
                        text_fg <= YELLOW;
                        start_x <= 8'd4;
                        start_y <= 7'd98;
                    end

                    5'd10:
                    begin
                        label_id <= player_crown ? L_CROWN : L_BLANK;
                        text_fg <= YELLOW;
                        start_x <= 8'd34;
                        start_y <= 7'd19;
                    end


                    5'd11:
                    begin
                        label_id <= L_BOT;
                        text_fg <= MAGENTA;
                        start_x <= 8'd116;
                        start_y <= 7'd19;
                    end

                    5'd12:
                    begin
                        label_id <= L_CASH;
                        text_fg <= WHITE;
                        start_x <= 8'd116;
                        start_y <= 7'd28;
                    end

                    5'd13:
                    begin
                        label_id <= L_NUM;
                        display_value <= bot_cash;
                        text_fg <= MAGENTA;
                        start_x <= 8'd116;
                        start_y <= 7'd35;
                    end

                    5'd14:
                    begin
                        label_id <= L_SHARES;
                        text_fg <= WHITE;
                        start_x <= 8'd116;
                        start_y <= 7'd45;
                    end

                    5'd15:
                    begin
                        label_id <= L_NUM;
                        display_value <= bot_shares;
                        text_fg <= MAGENTA;
                        start_x <= 8'd116;
                        start_y <= 7'd52;
                    end

                    5'd16:
                    begin
                        label_id <= L_LAST;
                        text_fg <= WHITE;
                        start_x <= 8'd116;
                        start_y <= 7'd63;
                    end

                    5'd17:
                    begin
                        label_id <= bot_trade_word;
                        text_fg <= bot_trade_color;
                        start_x <= 8'd116;
                        start_y <= 7'd70;
                    end

                    5'd18:
                    begin
                        label_id <= L_DOTS;
                        text_fg <= WHITE;
                        start_x <= 8'd116;
                        start_y <= 7'd84;
                    end

                    5'd19:
                    begin
                        label_id <= L_BUY;
                        text_fg <= MAGENTA;
                        start_x <= 8'd116;
                        start_y <= 7'd91;
                    end

                    5'd20:
                    begin
                        label_id <= L_SELL;
                        text_fg <= WHITE;
                        start_x <= 8'd116;
                        start_y <= 7'd98;
                    end

                    5'd21:
                    begin
                        label_id <= bot_crown ? L_CROWN : L_BLANK;
                        text_fg <= YELLOW;
                        start_x <= 8'd146;
                        start_y <= 7'd19;
                    end


                    5'd22:
                    begin
                        label_id <= L_PRICE;
                        text_fg <= WHITE;
                        start_x <= 8'd56;
                        start_y <= 7'd17;
                    end

                    5'd23:
                    begin
                        label_id <= L_NUM;
                        display_value <= current_price;

                        if (price_up)
                        begin
                            text_fg <= GREEN;
                        end

                        else
                        begin
                            text_fg <= RED;
                        end

                        start_x <= 8'd86;
                        start_y <= 7'd17;
                    end


                    5'd24:
                    begin
                        label_id <= L_COUNT;
                        text_fg <= WHITE;
                        start_x <= 8'd4;
                        start_y <= 7'd106;
                    end

                    default:
                    begin
                        label_id <= L_NUM;
                        display_value <= {7'd0, trade_qty};
                        text_fg <= CYAN;
                        start_x <= 8'd4;
                        start_y <= 7'd113;
                    end

                endcase
            end


            if (stat_timer == 12'd10)
            begin
                trigger_draw <= 1'b1;
            end

            else
            begin
                trigger_draw <= 1'b0;
            end
        end
    end


    // font.mif has 32 characters with 8 rows each
    reg [7:0] font_rom [255:0] /* synthesis ram_init_file = "font.mif" */;


    localparam [4:0] C_A = 5'd10;
    localparam [4:0] C_B = 5'd11;
    localparam [4:0] C_C = 5'd12;
    localparam [4:0] C_D = 5'd13;
    localparam [4:0] C_E = 5'd14;
    localparam [4:0] C_G = 5'd15;
    localparam [4:0] C_H = 5'd16;
    localparam [4:0] C_I = 5'd17;
    localparam [4:0] C_L = 5'd18;
    localparam [4:0] C_N = 5'd19;
    localparam [4:0] C_O = 5'd20;
    localparam [4:0] C_P = 5'd21;
    localparam [4:0] C_R = 5'd22;
    localparam [4:0] C_S = 5'd23;
    localparam [4:0] C_T = 5'd24;
    localparam [4:0] C_U = 5'd25;
    localparam [4:0] C_Y = 5'd26;
    localparam [4:0] C_SP = 5'd27;
    localparam [4:0] C_CROWN = 5'd28;


    localparam S_IDLE      = 3'd0;
    localparam S_CONVERT   = 3'd1;
    localparam S_FETCH     = 3'd2;
    localparam S_DRAW_ROW  = 3'd3;
    localparam S_NEXT_CHAR = 3'd4;
    localparam S_BCD       = 3'd5;
    localparam S_START     = 3'd6;

    reg [2:0] state;


    reg [19:0] bcd_digits;
    reg [2:0] char_pos;
    reg [2:0] row_count;
    reg [2:0] col_count;
    reg [7:0] pixel_data;
    reg [16:0] remaining;
    reg [2:0] bcd_idx;
    reg [3:0] count;
    reg [16:0] place_value;


    reg [29:0] label_str;

    always @(*)
    begin
        case (label_id)
            4'd1:  label_str = {C_P, C_L, C_A, C_Y, C_E, C_R};         // player
            4'd2:  label_str = {C_B, C_O, C_T, C_SP, C_SP, C_SP};      // bot
            4'd3:  label_str = {C_C, C_A, C_S, C_H, C_SP, C_SP};       // cash
            4'd4:  label_str = {C_S, C_H, C_A, C_R, C_E, C_S};         // shares
            4'd5:  label_str = {C_P, C_R, C_I, C_C, C_E, C_SP};        // price
            4'd6:  label_str = {C_L, C_A, C_S, C_T, C_SP, C_SP};       // last
            4'd7:  label_str = {C_B, C_O, C_U, C_G, C_H, C_T};         // bought
            4'd8:  label_str = {C_S, C_O, C_L, C_D, C_SP, C_SP};       // sold
            4'd9:  label_str = {C_N, C_O, C_N, C_E, C_SP, C_SP};       // none
            4'd10: label_str = {C_D, C_O, C_T, C_S, C_SP, C_SP};       // dots
            4'd11: label_str = {C_B, C_U, C_Y, C_SP, C_SP, C_SP};      // buy
            4'd12: label_str = {C_S, C_E, C_L, C_L, C_SP, C_SP};       // sell
            4'd15: label_str = {C_C, C_O, C_U, C_N, C_T, C_SP};        // count
            4'd13: label_str = {C_CROWN, C_SP, C_SP, C_SP, C_SP, C_SP}; // crown
            default: label_str = {C_SP, C_SP, C_SP, C_SP, C_SP, C_SP};  // blank, also erases the crown
        endcase
    end


    // numbers are 5 characters, words are 6, crown and blank are 1
    reg [2:0] last_pos;

    always @(*)
    begin
        if (label_id == 4'd0)
        begin
            last_pos = 3'd4;
        end

        else if (label_id == 4'd13 || label_id == 4'd14)
        begin
            last_pos = 3'd0;
        end

        else
        begin
            last_pos = 3'd5;
        end
    end


    reg [4:0] target_num;

    always @(*)
    begin
        if (label_id == 4'd0)
        begin
            case (char_pos)
                3'd0: target_num = {1'b0, bcd_digits[19:16]};
                3'd1: target_num = {1'b0, bcd_digits[15:12]};
                3'd2: target_num = {1'b0, bcd_digits[11:8]};
                3'd3: target_num = {1'b0, bcd_digits[7:4]};
                default: target_num = {1'b0, bcd_digits[3:0]};
            endcase
        end

        else
        begin
            case (char_pos)
                3'd0: target_num = label_str[29:25];
                3'd1: target_num = label_str[24:20];
                3'd2: target_num = label_str[19:15];
                3'd3: target_num = label_str[14:10];
                3'd4: target_num = label_str[9:5];
                default: target_num = label_str[4:0];
            endcase
        end
    end


    always @(*)
    begin
        case (bcd_idx)
            3'd4: place_value = 17'd10000;
            3'd3: place_value = 17'd1000;
            3'd2: place_value = 17'd100;
            3'd1: place_value = 17'd10;
            default: place_value = 17'd1;
        endcase
    end


    always @(posedge clk)
    begin
        if (!resetn)
        begin
            state <= S_IDLE;
            text_plot_req <= 1'b0;
            draw_done <= 1'b0;
        end

        else
        begin
            text_plot_req <= 1'b0;

            case (state)

                S_IDLE:
                begin
                    draw_done <= 1'b0;

                    if (trigger_draw)
                    begin
                        state <= S_CONVERT;
                    end
                end


                S_CONVERT:
                begin
                    if (label_id == 4'd0)
                    begin
                        remaining <= display_value;
                        bcd_idx <= 3'd4;
                        count <= 4'd0;
                        state <= S_BCD;
                    end

                    else
                    begin
                        state <= S_START;
                    end
                end


                // subtract each place value over and over to get the decimal digits
                S_BCD:
                begin
                    if (remaining >= place_value)
                    begin
                        remaining <= remaining - place_value;
                        count <= count + 1'b1;
                    end

                    else
                    begin
                        case (bcd_idx)
                            3'd4: bcd_digits[19:16] <= count;
                            3'd3: bcd_digits[15:12] <= count;
                            3'd2: bcd_digits[11:8]  <= count;
                            3'd1: bcd_digits[7:4]   <= count;
                            default: bcd_digits[3:0] <= count;
                        endcase

                        count <= 4'd0;

                        if (bcd_idx == 3'd0)
                        begin
                            state <= S_START;
                        end

                        else
                        begin
                            bcd_idx <= bcd_idx - 1'b1;
                        end
                    end
                end


                S_START:
                begin
                    char_pos <= 3'd0;
                    row_count <= 3'd0;
                    state <= S_FETCH;
                end


                S_FETCH:
                begin
                    pixel_data <= font_rom[{target_num, row_count}];
                    col_count <= 3'd0;
                    state <= S_DRAW_ROW;
                end


                S_DRAW_ROW:
                begin
                    // characters are 4 pixels apart but each draws 8 wide, the next one covers the extra
                    text_x <= start_x + {char_pos, 2'b00} + col_count;
                    text_y <= start_y + row_count;

                    // black pixels erase whatever was there before
                    if (pixel_data[7 - col_count] == 1'b1)
                    begin
                        text_color <= text_fg;
                    end

                    else
                    begin
                        text_color <= 3'b000;
                    end

                    text_plot_req <= 1'b1;

                    if (col_count == 3'd7)
                    begin

                        if (row_count == 3'd4)
                        begin
                            state <= S_NEXT_CHAR;
                        end

                        else
                        begin
                            row_count <= row_count + 1'b1;
                            state <= S_FETCH;
                        end

                    end

                    else
                    begin
                        col_count <= col_count + 1'b1;
                    end
                end


                S_NEXT_CHAR:
                begin
                    if (char_pos == last_pos)
                    begin
                        draw_done <= 1'b1;
                        state <= S_IDLE;
                    end

                    else
                    begin
                        char_pos <= char_pos + 1'b1;
                        row_count <= 3'd0;
                        state <= S_FETCH;
                    end
                end


                default:
                begin
                    state <= S_IDLE;
                end

            endcase
        end
    end

endmodule
