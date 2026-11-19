//the purpose of this code is handle the buying and selling of stocks
module trading(clock, resetn, buy, sell, price, cash, shares);
input clock, resetn, buy, sell;
input [16:0] price; //stores price of each stock
output reg [16:0] cash; //stores cash available
output reg [16:0] shares; //stores number of shares owned
always @(posedge clock) //cash and share prices only change on the positive edge of the clock
begin
    if(!resetn)
    begin
        cash<=10000; //each player starts out with 10000 dollars
        shares<=0;
    end
    else if(buy && !sell)//ensures that the player is not buying and selling at the same time
    begin
        if(cash>=price&&price!=0)//player must have enough cash to afford a stock
        begin
            cash<=cash-price; //updates remaining cash after player buys a stock
            shares<=shares+1; //number of shares owned increased by one
        end
    end
    else if(!buy && sell)//player is selling a stock
    begin
        if(shares>0&&price!=0)
        begin
            cash<=cash+price; //updates remaining cash after player sells a stock
            shares<=shares-1; //number of shares owned decreased by one
        end
    end
end
endmodule
