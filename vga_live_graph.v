module vga_live_graph (
    input clk,
    input resetn,
    input [5:0] current_day,     
    input [7:0] current_price,  
    output reg [7:0] vga_x,
    output reg [6:0] vga_y,
    output reg [2:0] vga_color,
    output reg vga_plot
);
    
    reg [5:0] last_day;

    always @(posedge clk) begin
        if (!resetn) begin
            vga_x <= 8'd0;
            vga_y <= 7'd0;
            vga_color <= 3'b000;
            vga_plot <= 1'b0;
            last_day <= 6'd63; 
        end else begin
            vga_plot <= 1'b0;

            if (current_day != last_day) begin
                
                vga_x <= 8'd48 + {2'b00, current_day};
                vga_y <= 7'd115 - current_price[7:1]; 

                vga_color <= 3'b010;
                vga_plot <= 1'b1;  

                last_day <= current_day; 
            end
        end
    end
endmodule