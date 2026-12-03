// DEV

//purpose of this code is to test the trading module (testing wrapper)
module tradingtester(clock, resetn, buy, sell, price, cash, shares);
input clock, resetn, buy, sell;
input [16:0] price; //stores price of each stock
output [16:0] cash; //stores cash available
output [16:0] shares; //stores number of shares owned
trading t1(.clock(clock),.resetn(resetn),.buy(buy),.sell(sell),.price(price),.cash(cash),.shares(shares));
endmodule