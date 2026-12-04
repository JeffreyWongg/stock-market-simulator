// JEFFREY

module keyboard_input (
    input CLOCK_50,
    input hard_resetn,
    input [9:0] SW,
    inout PS2_CLK,
    inout PS2_DAT,

    output reg kb_buy,
    output reg kb_sell,
    output resetn,
    output reg [9:0] trade_qty
);

    wire [7:0] kb_data;
    wire kb_data_en;

    // calling PS2 module to get the keyboard data translations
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

    reg key_is_digit;

    reg [3:0] key_digit; // 4 bits for the digit (maximum is 9)

    always @(*)
    begin
        key_is_digit = 1'b1; // everytime this always block is entered we assume key is a digit

        case (kb_data)
            // numbers 0 to 9 along the top row 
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

            default: // by default, the key is not a digit
            begin
                key_digit = 4'd0; // arbitrary and gets ignored
                key_is_digit = 1'b0;
            end
        endcase
    end

    // f0 means the next code is a key release, e0 means an extended key, both get skipped
    reg break_next;
    reg ext_next;

    // holds the currently pressed key to avoid repeats
    reg [7:0] held_code;

    // keeps reset low for a few clocks after esc
    reg [3:0] esc_cnt; // countdown for reset 
    reg [9:0] kb_qty; // the quantity of shares

    // old digit * 10 and then attach the new digit 
    wire [13:0] next_qty = {kb_qty, 3'b000} + {kb_qty, 1'b0} + key_digit; // 1'b0 multiplies by 2 while 3'b000 multiplies by 8 and then combine


    always @(posedge CLOCK_50)
    begin
        // by default there is nothing being sold or bought
        kb_buy <= 1'b0;
        kb_sell <= 1'b0;

        if (esc_cnt != 4'd0) // while the escape countdown is still running, it goes down by 1
        begin
            esc_cnt <= esc_cnt - 1'b1;
        end

        if (!hard_resetn) // if KEY_0 is pressed it just resets the values
        begin
            break_next <= 1'b0;
            ext_next <= 1'b0;
            held_code <= 8'd0;
            kb_qty <= 10'd0;
            esc_cnt <= 4'd0;
        end

        else if (kb_data_en) // a new byte is waiting to be entered pciked up by the keyboard
        begin

            // next code is a release
            if (kb_data == 8'hF0)
            begin
                break_next <= 1'b1;
            end

            // next code is a special key
            else if (kb_data == 8'hE0)
            begin
                ext_next <= 1'b1;
            end

            // it is a release so you can clear the temporary holding 
            else if (break_next)
            begin
                break_next <= 1'b0;
                ext_next <= 1'b0;
                held_code <= 8'd0;
            end

            // a special key's code so you clear the ext_next
            else if (ext_next)
            begin
                ext_next <= 1'b0;
            end

            // a new key press!
            else if (kb_data != held_code)
            begin
                held_code <= kb_data;

                // enter
                if (kb_data == 8'h5A)
                begin
                    kb_buy <= 1'b1;
                end

                // backspace
                else if (kb_data == 8'h66)
                begin
                    kb_sell <= 1'b1;
                end

                // escape
                else if (kb_data == 8'h76)
                begin
                    esc_cnt <= 4'd15;
                    kb_qty <= 10'd0;
                end

                // space clears the count
                else if (kb_data == 8'h29)
                begin
                    kb_qty <= 10'd0;
                end

                // digit key
                else if (key_is_digit && kb_qty < 10'd100)
                begin
                    kb_qty <= next_qty[9:0];
                end

            end

        end
    end

    wire kb_reset = (esc_cnt != 4'd0);
    assign resetn = hard_resetn & ~kb_reset;

    // typed count wins, otherwise the switches are used
    always @(*)
    begin
        if (kb_qty != 10'd0)
            trade_qty = kb_qty;
        else
            trade_qty = SW;
    end

endmodule