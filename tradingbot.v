
 //the purpose of this code is to make the bot automatically buy and sell stocks based on price changes
module tradingbot(clock,resetn,stop,price,cash,shares,buy,sell);
input clock,resetn,stop;
input [16:0] price,cash,shares;
output reg buy,sell;

reg [16:0] oldPrice; //stores the previous stock price

always @(posedge clock)
begin
    oldPrice<=price; //updates the previous stock price
end

//bot decides whether to buy or sell a stock
always @(*)
begin
    buy=0;
    sell=0;

    if(resetn)
    begin
        if(!stop) //bot can only trade when the game is running
        begin
            if(price!=0)
            begin
                if(price<oldPrice) //bot buys when the stock price decreases
                begin
                    if(cash>=price) //bot must have enough cash to buy a stock
                    begin
                        buy=1;
                    end
                end
                else if(price>oldPrice) //bot sells when the stock price increases
                begin
                    if(shares>0) //bot must own shares before selling
                    begin
                        sell=1;
                    end
                end
            end
        end
    end
end

endmodule
