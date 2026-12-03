module vga_display_controller (
    input clk,
    input resetn,
    input [5:0] current_day,
    
    input [7:0] graph_x,
    input [6:0] graph_y,
    input [2:0] graph_color,
    input graph_plot_request,

    input [7:0] text_x,
    input [6:0] text_y,
    input [2:0] text_color,
    input text_plot_request,

    output reg [7:0] vga_x,
    output reg [6:0] vga_y,
    output reg [2:0] vga_color,
    output reg vga_plot
);

    localparam STATE_PLAYING   = 2'd0;
    localparam STATE_GAME_OVER = 2'd1;

    reg current_state;

    always @(posedge clk) begin
        if (!resetn) begin
            current_state <= STATE_PLAYING;
            vga_plot <= 1'b0;
        end else begin
            
            if (current_day == 6'd63) 
            begin
                current_state <= STATE_GAME_OVER;
            end

            case (current_state)
                STATE_PLAYING: begin
                    if (graph_plot_request) begin
                        vga_x <= graph_x;
                        vga_y <= graph_y;
                        vga_color <= graph_color;
                        vga_plot <= 1'b1;
                    end 
                    else if (text_plot_request) begin
                        vga_x <= text_x;
                        vga_y <= text_y;
                        vga_color <= text_color;
                        vga_plot <= 1'b1;
                    end 
                    else begin
                        vga_plot <= 1'b0; 
                    end
                end

                STATE_GAME_OVER: begin
                end
            endcase
        end
    end
endmodule