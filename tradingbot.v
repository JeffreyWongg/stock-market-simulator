// DEV

//the bot buys when a falling trend starts rising and sells when a rising trend starts falling
module tradingbot(clock,resetn,stop,price,cash,shares,buy,sell);
input clock,resetn,stop;
input [16:0] price,cash,shares;
output reg buy,sell;

reg [16:0] oldPrice;
reg [1:0] riseCount,dropCount;
reg havePrice;

//remember whether the price has been rising or falling
always @(posedge clock)
begin
    if(!resetn)
    begin
        oldPrice<=0;
        riseCount<=0;
        dropCount<=0;
        havePrice<=0;
    end
    else if(!havePrice)
    begin
        if(price!=0)
        begin
            oldPrice<=price;
            havePrice<=1;
        end
    end
    else if(price!=0 && price!=oldPrice)
    begin
        oldPrice<=price;
        if(price>oldPrice)
        begin
            if(riseCount<2)
                riseCount<=riseCount+1;
            dropCount<=0;
        end
        else
        begin
            if(dropCount<2)
                dropCount<=dropCount+1;
            riseCount<=0;
        end
    end
end

//buy after two drops and a rise, sell after two rises and a drop
always @(*)
begin
    buy=0;
    sell=0;
    if(resetn)
    begin
        if(!stop && havePrice && price!=0 && price!=oldPrice)
        begin
            if(price>oldPrice)
            begin
                if(dropCount==2)
                begin
                    if(cash>=price)
                        buy=1;
                end
            end
            else if(price<oldPrice)
            begin
                if(riseCount==2)
                begin
                    if(shares>0)
                        sell=1;
                end
            end
        end
    end
end
endmodule
