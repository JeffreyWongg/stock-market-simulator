module vga_text_plotter (
    input clk,
    input resetn,
    
    input [16:0] display_value, 
    input [7:0] start_x,        
    input [6:0] start_y,
    input trigger_draw,         

    output reg [7:0] text_x,
    output reg [6:0] text_y,
    output reg [2:0] text_color,
    output reg text_plot_req,
    output reg draw_done
);


    reg [7:0] font_rom [255:0] /* synthesis ram_init_file = "font.mif" */;

    localparam S_IDLE      = 3'd0;
    localparam S_CONVERT   = 3'd1;
    localparam S_FETCH     = 3'd2; 
    localparam S_DRAW_ROW  = 3'd3; 
    localparam S_NEXT_CHAR = 3'd4; 

    reg [2:0] state;

    reg [19:0] bcd_digits;   // Holds up to 5 decimal digits (4 bits each)
    reg [2:0] current_digit; // 0 to 4 (which of the 5 digits we are drawing)
    reg [2:0] row_count;     // 0 to 7 (which row of the 8x8 character cell)
    reg [2:0] col_count;     // 0 to 7 (which pixel in the row)
    reg [7:0] pixel_data;    // The byte fetched from ROM
    reg [3:0] target_num;    // The actual 0-9 value we are currently drawing

    always @(posedge clk) begin
        if (!resetn) begin
            state <= S_IDLE;
            text_plot_req <= 1'b0;
            draw_done <= 1'b0;
        end else begin
            
            text_plot_req <= 1'b0; 

            case (state)
                S_IDLE: begin
                    draw_done <= 1'b0;
                    if (trigger_draw) begin
                        state <= S_CONVERT;
                    end
                end

                S_CONVERT: begin
                    current_digit <= 3'd4;
                    row_count <= 3'd0;
                    state <= S_FETCH;
                end

                S_FETCH: begin
                    case (current_digit)
                        3'd4: target_num = bcd_digits[19:16];
                        3'd3: target_num = bcd_digits[15:12];
                        3'd2: target_num = bcd_digits[11:8];
                        3'd1: target_num = bcd_digits[7:4];
                        3'd0: target_num = bcd_digits[3:0];
                        default: target_num = 4'd0;
                    endcase

                    pixel_data <= font_rom[{target_num, row_count}]; 
                    
                    col_count <= 3'd0;
                    state <= S_DRAW_ROW;
                end

                S_DRAW_ROW: begin
                    text_x <= start_x + {current_digit * 8} + col_count; 
                    text_y <= start_y + row_count;

                    if (pixel_data[7 - col_count] == 1'b1) begin
                        text_color <= 3'b111; // White text
                        text_plot_req <= 1'b1;
                    end

                    if (col_count == 3'd7) begin
                        if (row_count == 3'd7) begin
                            state <= S_NEXT_CHAR; 
                        end else begin
                            row_count <= row_count + 1'b1;
                            state <= S_FETCH; 
                        end
                    end else begin
                        col_count <= col_count + 1'b1;
                    end
                end

                S_NEXT_CHAR: begin
                    if (current_digit == 3'd0) begin
                        draw_done <= 1'b1;
                        state <= S_IDLE;
                    end else begin
                        current_digit <= current_digit - 1'b1;
                        row_count <= 3'd0;
                        state <= S_FETCH;
                    end
                end
            endcase
        end
    end
endmodule