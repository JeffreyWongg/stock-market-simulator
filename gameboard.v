
//the purpose of this code is to connect the trading game to the switches, buttons and leds on the board
module gameboard(CLOCK_50,SW,KEY,LEDR);
input CLOCK_50; //50 mhz clock
input [9:0] SW; //switches used to buy, sell and set stock prices
input [3:0] KEY; //buttons on the board
output reg [9:0] LEDR; //displays game results and shares

wire resetn=KEY[0]; //KEY0 resets the game
wire [16:0] price=SW[9:4]; //switches temporarily control the stock price

wire [16:0] playerCash,playerShares;
wire [16:0] botCash,botShares;
wire game_over; //checks if the game has ended
wire [1:0] winner; //stores who won the game

reg buy1,buy2,oldBuy;
reg sell1,sell2,oldSell;
reg end1,end2;

reg buy,sell;

//stores the current and previous switch values
always @(posedge CLOCK_50)
begin
    if(!resetn)
    begin
        buy1<=0;
        buy2<=0;
        oldBuy<=0;
        sell1<=0;
        sell2<=0;
        oldSell<=0;
        end1<=0;
        end2<=0;
    end
    else
    begin
        buy1<=SW[1];
        buy2<=buy1;
        oldBuy<=buy2;

        sell1<=SW[2];
        sell2<=sell1;
        oldSell<=sell2;

        end1<=SW[3];
        end2<=end1;
    end
end

//ensures that each switch press only buys or sells one stock
always @(*)
begin
    buy=0;
    sell=0;

    if(buy2)
    begin
        if(!oldBuy) //checks if the buy switch was just turned on
        begin
            buy=1;
        end
    end

    if(sell2)
    begin
        if(!oldSell) //checks if the sell switch was just turned on
        begin
            sell=1;
        end
    end
end

//connects the game logic to the board
game g1(.clock(CLOCK_50),.resetn(resetn),.end_game(end2),.player_buy(buy),.player_sell(sell),.price(price),.playerCash(playerCash),.playerShares(playerShares),.botCash(botCash),.botShares(botShares),.game_over(game_over),.winner(winner));

//displays the game results using leds
always @(*)
begin
    LEDR=0;

    if(game_over)
    begin
        LEDR[0]=1; //turns on when the game ends
    end

    if(winner==1)
    begin
        LEDR[1]=1; //player wins
    end
    else if(winner==2)
    begin
        LEDR[2]=1; //bot wins
    end
    else if(winner==3)
    begin
        LEDR[3]=1; //game is a tie
    end

    LEDR[6:4]=playerShares[2:0]; //displays players shares in binary using 3 LEDs
    LEDR[9:7]=botShares[2:0]; //displays bots shares in binary using 3 LEDs
end

endmodule
