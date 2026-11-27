
//the purpose of this code is to connect the player and bot trading modules and determine the winner
module game(clock,resetn,end_game,player_buy,player_sell,price,playerCash,playerShares,botCash,botShares,game_over,winner);
input clock,resetn,end_game,player_buy,player_sell;
input [16:0] price; //current stock price

output [16:0] playerCash,playerShares,botCash,botShares; //stores cash and shares for both players
output reg game_over; //checks if the game has ended
output reg [1:0] winner; //stores who won the game

wire botBuy,botSell;
reg buy,sell,stop;

reg [16:0] endPrice; //stores the stock price when the game ends
wire [33:0] playerStocks,botStocks;
wire [34:0] playerTotal,botTotal;

//stops the player and bot from trading when the game ends
always @(*)
begin
    stop=0;
    buy=0;
    sell=0;

    if(game_over)
    begin
        stop=1;
    end
    else if(end_game)
    begin
        stop=1;
    end
    else
    begin
        if(player_buy)
        begin
            buy=1;
        end
        if(player_sell)
        begin
            sell=1;
        end
    end
end

//handles the players buying and selling
trading player(.clock(clock),.resetn(resetn),.buy(buy),.sell(sell),.price(price),.cash(playerCash),.shares(playerShares));

//bot decides when to buy or sell
tradingbot bot1(.clock(clock),.resetn(resetn),.stop(stop),.price(price),.cash(botCash),.shares(botShares),.buy(botBuy),.sell(botSell));

//handles the bots buying and selling
trading bot2(.clock(clock),.resetn(resetn),.buy(botBuy),.sell(botSell),.price(price),.cash(botCash),.shares(botShares));

//ends the game and saves the final stock price
always @(posedge clock)
begin
    if(!resetn)
    begin
        game_over<=0;
        endPrice<=0;
    end
    else if(end_game)
    begin
        if(!game_over)
        begin
            game_over<=1;
            endPrice<=price; //saves the price when the game ends
        end
    end
end

//calculates the value of shares owned by each player
assign playerStocks=playerShares*endPrice;
assign botStocks=botShares*endPrice;

//calculates total money including cash and shares
assign playerTotal=playerCash+playerStocks;
assign botTotal=botCash+botStocks;

//compares the total money of both players to determine the winner
always @(*)
begin
    if(!game_over)
    begin
        winner=0; //game is still running
    end
    else if(playerTotal>botTotal)
    begin
        winner=1; //player wins
    end
    else if(botTotal>playerTotal)
    begin
        winner=2; //bot wins
    end
    else
    begin
        winner=3; //game is a tie
    end
end

endmodule
