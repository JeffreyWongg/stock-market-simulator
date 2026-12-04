// JEFFREY

module vga_live_graph (
    input clk,
    input resetn,
    input [5:0] current_day,
    input [7:0] current_price,
    input [16:0] player_shares,
    input [16:0] bot_shares,
    output reg [7:0] vga_x,
    output reg [6:0] vga_y,
    output reg [2:0] vga_color,
    output reg vga_plot,

    output clearing,
    output price_up,
    output reg [1:0] last_player_trade,
    output reg [1:0] last_bot_trade
);

    // colors are r g b: 010 green, 100 red, 011 cyan, 110 yellow, 101 magenta, 111 white
    // first two states wipe the screen after a reset
    localparam S_CLEAR_BOX = 3'd0;
    localparam S_CLEAR_HDR = 3'd1;
    localparam S_IDLE      = 3'd2;
    localparam S_WAIT      = 3'd3;
    localparam S_START     = 3'd4;
    localparam S_DRAW      = 3'd5;
    localparam S_HDR       = 3'd6;

    reg [2:0] state;
    reg [5:0] last_day;

    assign clearing = (state == S_CLEAR_BOX) || (state == S_CLEAR_HDR);


    reg [7:0] clear_x;
    reg [6:0] clear_y;


    reg [7:0] bar_x;
    reg [6:0] bar_y;
    reg [2:0] bar_color;
    reg [6:0] cur_top_y;
    reg [7:0] prev_price;

    // green bar means the price went up
    assign price_up = (bar_color == 3'b010);


    reg [6:0] hdr_row;


    // a dot waits here until the drawing state is free
    reg pend_player_buy;
    reg pend_player_sell;
    reg pend_bot_buy;
    reg pend_bot_sell;

    reg [16:0] prev_player_shares;
    reg [16:0] prev_bot_shares;


    // bar height is (price - 150) * 3, so prices need to stay between 150 and 178
    wire [7:0] raw_diff = current_price - 8'd150;
    reg [7:0] diff;

    always @(*)
    begin
        if (current_price < 8'd150)
        begin
            diff = 8'd0;
        end

        else if (raw_diff > 8'd28)
        begin
            diff = 8'd28;
        end

        else
        begin
            diff = raw_diff;
        end
    end

    wire [7:0] height = diff + diff + diff;
    wire [6:0] top_y = 7'd115 - height[6:0];


    // trade dots sit above the bar, player 3 pixels up and bot 6 pixels up
    wire [6:0] player_mark_y = cur_top_y - 7'd3;
    wire [6:0] bot_mark_y    = cur_top_y - 7'd6;


    always @(posedge clk)
    begin
        // full reset on the graph
        if (!resetn)
        begin
            state <= S_CLEAR_BOX; // changes the state
            clear_x <= 8'd48;
            clear_y <= 7'd17;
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
            last_player_trade <= 2'd0;
            last_bot_trade <= 2'd0;
        end

        else
        begin
            vga_plot <= 1'b0; // by default plot is off

            case (state)

                S_CLEAR_BOX: // clear out the box (reset)
                begin
                    vga_x <= clear_x;
                    vga_y <= clear_y;
                    vga_color <= 3'b000;
                    vga_plot <= 1'b1;

                    // if x is less than 111 then go to the right
                    if (clear_x < 8'd111)
                    begin
                        clear_x <= clear_x + 1'b1;
                    end

                    // if y is less than 115 then go down and go back to 48 (left-most)
                    else if (clear_y < 7'd115)
                    begin
                        clear_x <= 8'd48;
                        clear_y <= clear_y + 1'b1;
                    end

                    // means the entire box is blacked out so change state
                    else
                    begin
                        clear_x <= 8'd48;
                        clear_y <= 7'd5;
                        state <= S_CLEAR_HDR;
                    end
                end


                S_CLEAR_HDR: // clear the progress bar
                begin
                    vga_x <= clear_x;
                    vga_y <= clear_y;
                    vga_color <= 3'b000;
                    vga_plot <= 1'b1;

                    if (clear_x < 8'd111) // if clear is less than 111
                    begin
                        clear_x <= clear_x + 1'b1; // iterate through and move right
                    end

                    else if (clear_y < 7'd10) // less than 10 (bottom of the bar)
                    begin
                        clear_x <= 8'd48; // go back to the left most position
                        clear_y <= clear_y + 1'b1;
                    end

                    else
                    begin
                        state <= S_IDLE; // change state to IDLE
                    end
                end


                S_IDLE:
                begin
                    if (current_day != last_day) 
                    begin
                        last_day <= current_day; // remember the day
                        state <= S_WAIT; // change the state to WAIT
                    end

                    else if (pend_player_buy) // draw a cyan dot
                    begin
                        vga_x <= bar_x;
                        vga_y <= player_mark_y; // y value is 3 pixels above the top of the bar
                        vga_color <= 3'b011;
                        vga_plot <= 1'b1;
                        pend_player_buy <= 1'b0;
                    end

                    else if (pend_player_sell) // draw a yellow dot
                    begin
                        vga_x <= bar_x;
                        vga_y <= player_mark_y; 
                        vga_color <= 3'b110;
                        vga_plot <= 1'b1;
                        pend_player_sell <= 1'b0;
                    end

                    else if (pend_bot_buy) // draw a magenta dot
                    begin
                        vga_x <= bar_x;
                        vga_y <= bot_mark_y; // y value is 6 pixels above the top of the bar
                        vga_color <= 3'b101;
                        vga_plot <= 1'b1;
                        pend_bot_buy <= 1'b0;
                    end

                    else if (pend_bot_sell) // draw a white dot
                    begin
                        vga_x <= bar_x;
                        vga_y <= bot_mark_y;
                        vga_color <= 3'b111;
                        vga_plot <= 1'b1;
                        pend_bot_sell <= 1'b0;
                    end
                end


                // price updates one clock after the day does
                S_WAIT:
                begin
                    state <= S_START; // in the waiting state we automatically move to start
                end


                S_START: 
                begin
                    bar_x <= 8'd48 + {2'b00, last_day}; // 48 + the day
                    bar_y <= top_y; // start at the top of the bar
                    cur_top_y <= top_y; // temp

                    if (current_price >= prev_price) 
                    begin
                        bar_color <= 3'b010; // green!
                    end

                    else
                    begin
                        bar_color <= 3'b100; // red!
                    end

                    prev_price <= current_price; // keep track of price
                    state <= S_DRAW; // change state
                end


                S_DRAW:
                begin
                    vga_x <= bar_x;
                    vga_y <= bar_y;
                    vga_color <= bar_color;
                    vga_plot <= 1'b1; // plot is true!!!!

                    if (bar_y == 7'd115) // if bar is at the bottom (done printing)
                    begin
                        hdr_row <= 7'd5; // set the proress row to 5
                        state <= S_HDR; // now update the HDR as well
                    end

                    else
                    begin
                        bar_y <= bar_y + 1'b1; // otherwise move down 1 pixel and stay
                    end
                end


                S_HDR:
                begin
                    vga_x <= bar_x;
                    vga_y <= hdr_row;
                    vga_color <= 3'b110;
                    vga_plot <= 1'b1;

                    if (hdr_row == 7'd10) // if the HDR is at the bottom
                    begin
                        state <= S_IDLE; // go back to idle
                    end

                    else
                    begin
                        hdr_row <= hdr_row + 1'b1; // repeats till rows 5-10 are filled in
                    end
                end


                default:
                begin
                    state <= S_IDLE;
                end

            endcase


            // share count changing means a trade really happened
            prev_player_shares <= player_shares;
            prev_bot_shares <= bot_shares;

            if (player_shares > prev_player_shares) // player bought
            begin
                pend_player_buy <= 1'b1;
                last_player_trade <= 2'd1;
            end

            if (player_shares < prev_player_shares) // player sold
            begin
                pend_player_sell <= 1'b1;
                last_player_trade <= 2'd2;
            end

            if (bot_shares > prev_bot_shares) // bot bought
            begin
                pend_bot_buy <= 1'b1;
                last_bot_trade <= 2'd1;
            end

            if (bot_shares < prev_bot_shares) // bot sold
            begin
                pend_bot_sell <= 1'b1;
                last_bot_trade <= 2'd2;
            end
        end
    end

endmodule
