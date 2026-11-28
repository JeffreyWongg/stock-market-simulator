module vga_winner_screen (
    input clk,
    input resetn,
    input game_over,
    input [1:0] winner,
    output reg [7:0] vga_x,
    output reg [6:0] vga_y,
    output reg [2:0] vga_color,
    output reg plot_req
);

    // Hardcoded coordinate bounds to draw blocky pixel-art letters
    wire draw_W = ((vga_x >= 40 && vga_x <= 55) && (vga_y >= 30 && vga_y <= 90)) ||  // Left bar
                  ((vga_x >= 105 && vga_x <= 120) && (vga_y >= 30 && vga_y <= 90)) || // Right bar
                  ((vga_x >= 72 && vga_x <= 87) && (vga_y >= 50 && vga_y <= 90)) ||  // Middle peak
                  ((vga_x >= 40 && vga_x <= 120) && (vga_y >= 80 && vga_y <= 90));   // Bottom connector

    wire draw_L = ((vga_x >= 55 && vga_x <= 70) && (vga_y >= 30 && vga_y <= 90)) ||  // Left bar
                  ((vga_x >= 55 && vga_x <= 105) && (vga_y >= 80 && vga_y <= 90));   // Bottom bar

    wire draw_T = ((vga_x >= 40 && vga_x <= 120) && (vga_y >= 30 && vga_y <= 45)) || // Top bar
                  ((vga_x >= 72 && vga_x <= 87) && (vga_y >= 30 && vga_y <= 90));    // Middle stem

    always @(posedge clk) begin
        if (!resetn) begin
            vga_x <= 0; vga_y <= 0; plot_req <= 0;
        end else if (game_over) begin
            plot_req <= 1'b1;
            
            // Sweep the entire 160x120 screen continuously
            if (vga_x < 159) vga_x <= vga_x + 1'b1;
            else begin
                vga_x <= 0;
                if (vga_y < 119) vga_y <= vga_y + 1'b1;
                else vga_y <= 0;
            end

            // Paint the screen based on the winner
            if (winner == 2'd1) begin // PLAYER WINS
                vga_color <= draw_W ? 3'b111 : 3'b010; // White W on Green background
            end else if (winner == 2'd2) begin // BOT WINS (LOSE)
                vga_color <= draw_L ? 3'b111 : 3'b100; // White L on Red background
            end else begin // TIE
                vga_color <= draw_T ? 3'b111 : 3'b011; // White T on Cyan background
            end
            
        end else begin
            plot_req <= 1'b0; // Stay dormant while game is playing
        end
    end
endmodule