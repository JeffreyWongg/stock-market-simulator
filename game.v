// DEV

module game(clock, resetn, end_game, player_buy, player_sell, player_quantity, price, playerCash, playerShares, botCash, botShares, game_over, winner);
    input clock, resetn, end_game, player_buy, player_sell;
    input [9:0] player_quantity;
    input [16:0] price; 

    output [16:0] playerCash, playerShares, botCash, botShares; 
    output reg game_over; 
    output reg [1:0] winner; 

    wire botBuy, botSell;
    wire [16:0] playerCashRaw, playerSharesRaw, botCashRaw, botSharesRaw;
    reg buy, sell, stop;
    reg [16:0] endPrice; 
    wire [33:0] playerStocks, botStocks;
    wire [34:0] playerTotal, botTotal;

    always @(*) begin
        stop=0; buy=0; sell=0;
        if(game_over || end_game) stop=1;
        else begin
            if(player_buy) buy=1;
            if(player_sell) sell=1;
        end
    end

    // Player uses the switch quantity
    trading player(.clock(clock), .resetn(resetn), .buy(buy), .sell(sell), .price(price), .quantity(player_quantity), .cash(playerCashRaw), .shares(playerSharesRaw));

    // Bot logic
    tradingbot bot1(.clock(clock), .resetn(resetn), .stop(stop), .price(price), .cash(botCashRaw), .shares(botSharesRaw), .buy(botBuy), .sell(botSell));
    trading bot2(.clock(clock), .resetn(resetn), .buy(botBuy), .sell(botSell), .price(price), .quantity(10'd1), .cash(botCashRaw), .shares(botSharesRaw));

    always @(posedge clock) begin
        if(!resetn) begin
            game_over<=0;
            endPrice<=0;
        end else if(end_game && !game_over) begin
            game_over<=1;
            endPrice<=price; 
        end
    end

    assign playerStocks = playerSharesRaw * endPrice;
    assign botStocks = botSharesRaw * endPrice;
    assign playerTotal = playerCashRaw + playerStocks;
    assign botTotal = botCashRaw + botStocks;

    // Show the final value as cash and clear the displayed shares when the game ends
    assign playerCash = game_over ? playerTotal[16:0] : playerCashRaw;
    assign playerShares = game_over ? 0 : playerSharesRaw;
    assign botCash = game_over ? botTotal[16:0] : botCashRaw;
    assign botShares = game_over ? 0 : botSharesRaw;

    always @(*) begin
        if(!game_over) winner=0; 
        else if(playerTotal > botTotal) winner=1; 
        else if(botTotal > playerTotal) winner=2; 
        else winner=3; 
    end
endmodule
