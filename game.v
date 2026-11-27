module game(clock, resetn, end_game, player_buy, player_sell, player_quantity, price, playerCash, playerShares, botCash, botShares, game_over, winner);
    input clock, resetn, end_game, player_buy, player_sell;
    input [9:0] player_quantity;
    input [16:0] price; 

    output [16:0] playerCash, playerShares, botCash, botShares; 
    output reg game_over; 
    output reg [1:0] winner; 

    wire botBuy, botSell;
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
    trading player(.clock(clock), .resetn(resetn), .buy(buy), .sell(sell), .price(price), .quantity(player_quantity), .cash(playerCash), .shares(playerShares));

    // Bot logic
    tradingbot bot1(.clock(clock), .resetn(resetn), .stop(stop), .price(price), .cash(botCash), .shares(botShares), .buy(botBuy), .sell(botSell));
    trading bot2(.clock(clock), .resetn(resetn), .buy(botBuy), .sell(botSell), .price(price), .quantity(10'd1), .cash(botCash), .shares(botShares));

    always @(posedge clock) begin
        if(!resetn) begin
            game_over<=0;
            endPrice<=0;
        end else if(end_game && !game_over) begin
            game_over<=1;
            endPrice<=price; 
        end
    end

    assign playerStocks = playerShares * endPrice;
    assign botStocks = botShares * endPrice;
    assign playerTotal = playerCash + playerStocks;
    assign botTotal = botCash + botStocks;

    always @(*) begin
        if(!game_over) winner=0; 
        else if(playerTotal > botTotal) winner=1; 
        else if(botTotal > playerTotal) winner=2; 
        else winner=3; 
    end
endmodule