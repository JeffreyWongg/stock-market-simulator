// JEFFREY

// Keyboard (PS/2) input
//   Enter = buy, Backspace = sell, Esc = reset, 0-9 = type the share count, Space = clear the count
module keyboard_input (
    input CLOCK_50,
    input hard_resetn,        // KEY0 on the board (active low)
    input [9:0] SW,
    inout PS2_CLK,
    inout PS2_DAT,

    output reg kb_buy,        // one clock pulses
    output reg kb_sell,
    output resetn,            // KEY0 or Esc (active low), used by the whole design
    output [9:0] trade_qty    // shares per buy or sell: typed number if there is one, otherwise the switches
);

    wire [7:0] kb_data;
    wire kb_data_en;

    PS2_Controller PS2 (
        .CLOCK_50(CLOCK_50),
        .reset(~hard_resetn),
        .PS2_CLK(PS2_CLK),
        .PS2_DAT(PS2_DAT),
        .the_command(8'h00),
        .send_command(1'b0),
        .command_was_sent(),
        .error_communication_timed_out(),
        .received_data(kb_data),
        .received_data_en(kb_data_en)
    );

    // Turn the key code into a digit (only the top-row number keys)
    reg key_is_digit;
    reg [3:0] key_digit;
    always @(*) begin
        key_is_digit = 1'b1;
        case (kb_data)
            8'h45: key_digit = 4'd0;
            8'h16: key_digit = 4'd1;
            8'h1E: key_digit = 4'd2;
            8'h26: key_digit = 4'd3;
            8'h25: key_digit = 4'd4;
            8'h2E: key_digit = 4'd5;
            8'h36: key_digit = 4'd6;
            8'h3D: key_digit = 4'd7;
            8'h3E: key_digit = 4'd8;
            8'h46: key_digit = 4'd9;
            default: begin key_digit = 4'd0; key_is_digit = 1'b0; end
        endcase
    end

    reg break_next;        // the next code is a key release (it came after F0)
    reg ext_next;          // the next code belongs to an extended key (it came after E0), ignored
    reg [7:0] held_code;   // key currently held down, so holding a key only counts once
    reg [3:0] esc_cnt;     // keeps the reset active for a few clocks after Esc
    reg [9:0] kb_qty;      // typed share count (0 to 999), 0 = nothing typed

    wire [13:0] next_qty = {kb_qty, 3'b000} + {kb_qty, 1'b0} + key_digit;   // kb_qty * 10 + digit

    always @(posedge CLOCK_50) begin
        kb_buy <= 1'b0;
        kb_sell <= 1'b0;
        if (esc_cnt != 4'd0) esc_cnt <= esc_cnt - 1'b1;

        if (!hard_resetn) begin
            break_next <= 1'b0;
            ext_next <= 1'b0;
            held_code <= 8'd0;
            kb_qty <= 10'd0;
            esc_cnt <= 4'd0;
        end else if (kb_data_en) begin
            if (kb_data == 8'hF0) break_next <= 1'b1;
            else if (kb_data == 8'hE0) ext_next <= 1'b1;
            else if (break_next) begin
                break_next <= 1'b0;
                ext_next <= 1'b0;
                held_code <= 8'd0;
            end
            else if (ext_next) ext_next <= 1'b0;
            else if (kb_data != held_code) begin
                held_code <= kb_data;
                if (kb_data == 8'h5A) kb_buy <= 1'b1;                  // Enter
                else if (kb_data == 8'h66) kb_sell <= 1'b1;            // Backspace
                else if (kb_data == 8'h76) begin                       // Esc
                    esc_cnt <= 4'd15;
                    kb_qty <= 10'd0;
                end
                else if (kb_data == 8'h29) kb_qty <= 10'd0;            // Space
                else if (key_is_digit && kb_qty < 10'd100) kb_qty <= next_qty[9:0];
            end
        end
    end

    wire kb_reset = (esc_cnt != 4'd0);
    assign resetn = hard_resetn & ~kb_reset;

    // Typed count wins; if nothing has been typed the switches are used
    assign trade_qty = (kb_qty != 10'd0) ? kb_qty : SW;

endmodule
