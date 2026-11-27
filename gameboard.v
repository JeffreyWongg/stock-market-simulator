module gameboard(
    input CLOCK_50,
    input [9:0] SW,
    input [3:0] KEY,
    output reg [9:0] LEDR,
    
    // NEW OUTPUTS: Exposes internal game data to the VGA modules
    output [16:0] price_out,
    output [16:0] playerCash_out
);

    wire resetn = KEY[0];
    wire [16:0] price = {11'd0, SW[9:4]};
    
    // Assigning the internal wires to the new output ports
    assign price_out = price;

    wire [16:0] playerCash, playerShares;
    wire [16:0] botCash, botShares;
    
    assign playerCash_out = playerCash;
    
    wire game_over; 
    wire [1:0] winner; 

    reg buy1, buy2, oldBuy;
    reg sell1, sell2, oldSell;
    reg end1, end2;
    reg buy, sell;

    always @(posedge CLOCK_50) begin
        if(!resetn) begin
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

    always @(*) 
    begin
        buy=0; 
        sell=0;
        
        if(buy2 && !oldBuy) buy=1;
        if(sell2 && !oldSell) sell=1;
    end

    //connects the game logic to the board
    game g1(
        .clock(CLOCK_50), .resetn(resetn), .end_game(end2),
        .player_buy(buy), .player_sell(sell), .price(price),
        .playerCash(playerCash), .playerShares(playerShares),
        .botCash(botCash), .botShares(botShares),
        .game_over(game_over), .winner(winner)
    );

    //displays the game results using leds
    always @(*) begin
        LEDR=0;

        if(game_over) LEDR[0]=1; //turns on when the game ends

        if(winner==1) LEDR[1]=1; //player wins
        else if(winner==2) LEDR[2]=1; //bot wins 
        else if(winner==3) LEDR[3]=1; //game is a tie
        
        LEDR[6:4]=playerShares[2:0]; //displays players shares in binary using 3 LEDs
        LEDR[9:7]=botShares[2:0]; //displays bots shares in binary using 3 LEDs
    end

endmodule