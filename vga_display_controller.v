// JEFFREY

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

    always @(posedge clk)
    begin
        // if resetn then the graph should be empty
        if (!resetn)
        begin
            vga_plot <= 1'b0;
        end

        else 
        begin
            if (graph_plot_request) // if the graph needs something to be plotted the graph wins because this is most important
            begin
                // sets the parameters for the vga adapter and set vga plot to true
                vga_x <= graph_x; // coords are determined from the price of the stock
                vga_y <= graph_y;
                vga_color <= graph_color; // red or green
                vga_plot <= 1'b1;
            end
            else if (text_plot_request) // if there needs to an update to the numbers/text 
            begin
                // update the parameters
                vga_x <= text_x;
                vga_y <= text_y;
                vga_color <= text_color;
                vga_plot <= 1'b1;
            end
            else // by default we keep the plot to be false (nothing to draw)
            begin
                vga_plot <= 1'b0;
            end
        end
    end

endmodule
