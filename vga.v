module vga (
    input clk,
    input resetn,
    output reg [7:0] vga_x,    // 0 to 159
    output reg [6:0] vga_y,    // 0 to 119
    output reg [2:0] vga_color,
    output reg vga_plot
);

    reg drawing_done;

    always @(posedge clk) begin
        if (!resetn) begin // if clicked on resetn button then it forces the
            vga_x <= 8'd0;
            vga_y <= 7'd0;
            vga_color <= 3'b000;  // 000 is black
            vga_plot <= 1'b1;     // Enable drawing
            drawing_done <= 1'b0;
        end 
        else if (!drawing_done) 
        begin
            if (vga_x == 8'd16 || vga_y == 7'd104) 
            begin
                vga_color <= 3'b111; // 111 is White
            end 
            
            else 
            begin
                vga_color <= 3'b000; // 000 is Black
            end

            if (vga_x == 8'd159)  // right edge
            begin
                vga_x <= 8'd0; 
                
                if (vga_y == 7'd119) // bottom edge
                begin
                    vga_plot <= 1'b0; // Stop drawing when bottom right is reached
                    drawing_done <= 1'b1; // drawing is done
                end 

                else 
                begin
                    vga_y <= vga_y + 1'b1; // move down to the next pixel
                end
            end 

            else 
            begin
                vga_x <= vga_x + 1'b1; // move right to the next pixel
            end
        end
    end
endmodule