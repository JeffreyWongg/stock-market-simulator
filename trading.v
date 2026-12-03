// DEV

//the purpose of this code is handle the buying and selling of stocks
module trading(clock, resetn, buy, sell, price, quantity, cash, shares);
    input clock, resetn, buy, sell;
    input [16:0] price;
    input [9:0] quantity; // Driven by the switches
    output reg [16:0] cash;
    output reg [16:0] shares;

    wire [33:0] total_cost = price * quantity;

    always @(posedge clock) begin
        if(!resetn) begin
            cash <= 10000;
            shares <= 0;
        end
        else if(buy && !sell) begin
            if(cash >= total_cost && price != 0 && quantity > 0) begin
                cash <= cash - total_cost;
                shares <= shares + quantity;
            end
        end
        else if(!buy && sell) begin
            if(shares >= quantity && price != 0 && quantity > 0) begin
                cash <= cash + total_cost;
                shares <= shares - quantity;
            end
        end
    end
endmodule