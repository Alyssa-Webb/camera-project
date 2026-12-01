`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2026 02:46:26 AM
// Design Name: 
// Module Name: VideoCaptureController_edge_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module VideoCaptureController_edge_tb;

    logic clk = 0;
    logic reset = 0;
    logic csync = 1;
    logic vsync = 1;

    logic [11:0] adc_sample = 0;
    logic adc_valid = 0;

    logic [7:0] pixel_value;
    logic [5:0] pixel_x;
    logic [5:0] pixel_y;
    logic pixel_valid;
    logic frame_end;

    int pixel_count = 0;
    int frame_count = 0;
    int pulse_errors = 0;
    int test_count = 0;
    int pass_count = 0;

    logic previous_frame_end = 0;

    always #5 clk = ~clk;

    VideoCaptureController #(
        .COLS(48),
        .ROWS(48),
        .START_DELAY(1050),
        .WINDOW_END(6050),
        .SKIP_LINES(0)
    ) dut (
        .clk(clk),
        .reset(reset),
        .csync(csync),
        .vsync(vsync),
        .adc_sample(adc_sample),
        .adc_valid(adc_valid),
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .frame_end(frame_end)
    );

    // Count pixels, frames, and pulse width errors
    always @(posedge clk) begin
        if (reset) begin
            pixel_count <= 0;
            frame_count <= 0;
            previous_frame_end <= 0;
            pulse_errors <= 0;
        end
        else begin
            if (pixel_valid)
                pixel_count <= pixel_count + 1;

            if (frame_end)
                frame_count <= frame_count + 1;

            if (frame_end && previous_frame_end) begin
                pulse_errors <= pulse_errors + 1;
                $error("frame_end lasted more than one cycle");
            end

            previous_frame_end <= frame_end;
        end
    end

    // Continuous ADC generator
    localparam int ADC_PERIOD = 104;

    initial begin
        adc_valid = 0;
        adc_sample = 0;

        forever begin
            repeat (ADC_PERIOD - 1) @(negedge clk);

            adc_sample = adc_sample + 12'd16;
            adc_valid = 1;

            @(negedge clk);
            adc_valid = 0;
        end
    end

    // Generate one VSYNC pulse
    task automatic send_vsync;
        @(negedge clk);
        vsync = 0;

        repeat (20) @(negedge clk);

        vsync = 1;
        repeat (10) @(negedge clk);
    endtask

    // Generate one video line
    task automatic send_line;
        @(negedge clk);
        csync = 0;

        repeat (470) @(negedge clk);
        csync = 1;

        repeat (5880) @(negedge clk);
    endtask

    // Wait until the controller selects a field
    task automatic start_selected_field;
        int attempts;
        bit started;

        attempts = 0;
        started = 0;

        while (!started && attempts < 4) begin
            send_vsync();
            @(negedge clk);

            if (dut.state == dut.WAIT_LINE)
                started = 1;
            else
                attempts++;
        end

        if (!started)
            $fatal(1, "Controller did not select a field");
    endtask

    // Report test result
    task automatic check_test(
        input bit condition,
        input string name
    );
        test_count++;

        if (condition) begin
            pass_count++;
            $display("PASS: %s", name);
        end
        else begin
            $error("FAIL: %s", name);
        end
    endtask

    initial begin
        reset = 1;
        repeat (5) @(negedge clk);
        reset = 0;

        $display("Starting Video Capture Edge Tests");

        // Test 1: Reset during capture
        start_selected_field();

        repeat (5)
            send_line();

        check_test(pixel_count > 0,
                   "Pixels captured before reset");

        @(negedge clk);
        reset = 1;

        repeat (3) @(negedge clk);

        check_test(dut.state == dut.WAIT_FRAME &&
                   dut.row_count == 0 &&
                   dut.pixel_count == 0 &&
                   frame_count == 0,
                   "Reset clears capture state");

        reset = 0;
        @(negedge clk);

        // Test 2: VSYNC interrupts an incomplete frame
        start_selected_field();

        repeat (10)
            send_line();

        check_test(frame_count == 0,
                   "No frame completed before interruption");

        send_vsync();

        check_test(dut.state == dut.WAIT_FRAME &&
                   frame_count == 0,
                   "VSYNC aborts incomplete frame");

        // Test 3: Recovery after interruption
        start_selected_field();

        repeat (48)
            send_line();

        repeat (20) @(negedge clk);

        check_test(frame_count == 1,
                   "Recovery completes one frame");

        // Test 4: frame_end pulse widthc
        check_test(pulse_errors == 0,
                   "frame_end is one clock cycle");

        $display("--------------------------------");
        $display("Tests passed: %0d / %0d",
                 pass_count, test_count);
        $display("Accepted pixels: %0d", pixel_count);
        $display("Completed frames: %0d", frame_count);
        $display("Pulse errors: %0d", pulse_errors);

        if (pass_count == test_count)
            $display("ALL EDGE TESTS PASSED");
        else
            $fatal(1, "Some edge tests failed");

        $finish;
    end

endmodule
