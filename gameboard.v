// DEV

module gameboard(
    input CLOCK_50,
    input resetn,                   // KEY0 or Esc (active low)
    input [3:0] KEY,                // KEY1 = buy, KEY2 = sell
    input kb_buy,                   // keyboard buy and sell pulses
    input kb_sell,
    input [9:0] trade_quantity,     // shares per buy or sell
    output reg [9:0] LEDR,

    output [16:0] price_out,
    output [16:0] playerCash_out,
    output [16:0] playerShares_out,
    output [16:0] botCash_out,
    output [16:0] botShares_out,
    output reg [5:0] current_day_out,
    output game_over_out,
    output [1:0] winner_out
);

    // ================= Game clock and prices =================
    // 5-Second Clock Divider (250,000,000 ticks at 50MHz)
    reg [27:0] delay_counter;
    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            delay_counter <= 0;
            current_day_out <= 0;
        end else if (delay_counter >= 28'd250_000_000) begin
            delay_counter <= 0;
            if (current_day_out < 6'd63)
                current_day_out <= current_day_out + 1'b1;
        end else begin
            delay_counter <= delay_counter + 1'b1;
        end
    end

    // Loads 64 days of stock prices directly from stock_data.mif
    (* ram_init_file = "stock_data.mif" *) reg [7:0] stock_rom [0:63];
    reg [16:0] price;

    always @(posedge CLOCK_50) begin
        price <= {9'd0, stock_rom[current_day_out]};
    end
    assign price_out = price;

    // Button Edge Detection (KEY1 or Enter = Buy, KEY2 or Backspace = Sell)
    reg buy_btn, sell_btn, old_buy, old_sell;
    reg buy_trigger, sell_trigger;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            buy_btn <= 0; old_buy <= 0; buy_trigger <= 0;
            sell_btn <= 0; old_sell <= 0; sell_trigger <= 0;
        end else begin
            buy_btn <= ~KEY[1] | kb_buy; old_buy <= buy_btn;
            buy_trigger <= (buy_btn && !old_buy);

            sell_btn <= ~KEY[2] | kb_sell; old_sell <= sell_btn;
            sell_trigger <= (sell_btn && !old_sell);
        end
    end

    wire [16:0] playerCash, playerShares, botCash, botShares;
    assign playerCash_out   = playerCash;
    assign playerShares_out = playerShares;
    assign botCash_out      = botCash;
    assign botShares_out    = botShares;

    wire game_over;
    wire [1:0] winner;
    assign game_over_out = game_over;
    assign winner_out = winner;

    game core_game (
        .clock(CLOCK_50), .resetn(resetn), .end_game(current_day_out == 6'd63),
        .player_buy(buy_trigger), .player_sell(sell_trigger),
        .player_quantity(trade_quantity), .price(price),
        .playerCash(playerCash), .playerShares(playerShares),
        .botCash(botCash), .botShares(botShares),
        .game_over(game_over), .winner(winner)
    );

    always @(*) begin
        LEDR = 10'd0;
        if(game_over) LEDR[0] = 1'b1;
        if(winner==1) LEDR[1] = 1'b1;
        else if(winner==2) LEDR[2] = 1'b1;
        else if(winner==3) LEDR[3] = 1'b1;

        LEDR[6:4] = playerShares[2:0];
        LEDR[9:7] = botShares[2:0];
    end
endmodule
