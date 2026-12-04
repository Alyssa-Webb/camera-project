`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/20/2026 01:32:26 AM
// Design Name: Xinyi
// Module Name: VideoCaptureController_tb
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


module VideoCaptureController_tb;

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

    // Count accepted pixels and completed frames
    always @(posedge clk) begin
        if (!reset) begin
            if (pixel_valid)
                pixel_count <= pixel_count + 1;

            if (frame_end)
                frame_count <= frame_count + 1;
        end
    end
    
    // Display the number of pixels captured in each row
    always @(posedge clk) begin
        if (!reset && dut.state == dut.LINE_DONE) begin
            $display("Row %0d: accepted %0d pixels",
                     dut.row_count, dut.pixel_count);
        end
    end
    
    int coordinate_errors = 0;
    int expected_x = 0;
    int expected_y = 0;
    
    always @(posedge clk) begin
        if (reset) begin
            expected_x = 0;
            expected_y = 0;
            coordinate_errors = 0;
        end
        else begin
            if (pixel_valid) begin
                if (pixel_x !== expected_x ||
                    pixel_y !== expected_y) begin
    
                    $error("Coordinate mismatch: expected (%0d,%0d), got (%0d,%0d)",
                           expected_x, expected_y,
                           pixel_x, pixel_y);
    
                    coordinate_errors++;
                end
    
                expected_x++;
            end
    
            if (dut.state == dut.LINE_DONE) begin
                expected_x = 0;
                expected_y++;
            end
        end
    end
    
    // Generate a VSYNC pulse
    task automatic send_vsync;
        @(negedge clk);
        vsync = 0;

        repeat (20) @(negedge clk);

        vsync = 1;
        repeat (10) @(negedge clk);
    endtask
    
    localparam int ADC_PERIOD = 104;
    localparam int ADC_PHASE = 0;
    
    // ADC runs continuously, independently of CSYNC
    initial begin
        adc_valid = 0;
        adc_sample = 0;
    
        repeat (ADC_PHASE) @(negedge clk);
    
        forever begin
            repeat (ADC_PERIOD - 1) @(negedge clk);
    
            adc_sample = adc_sample + 12'd16;
            adc_valid = 1;
    
            @(negedge clk);
            adc_valid = 0;
        end
    end

    task automatic send_line;
        @(negedge clk);
        csync = 0;
    
        // HSYNC pulse width: 4.7 us
        repeat (470) @(negedge clk);
        csync = 1;
    
        // Complete the remaining line period
        repeat (5880) @(negedge clk);
    endtask

    initial begin
        reset = 1;
        repeat (5) @(negedge clk);
        reset = 0;
    
        $display("Starting Continuous ADC Simulation");
    
        send_vsync();
    
        repeat (48)
            send_line();
    
        repeat (20) @(negedge clk);
    
        $display("Accepted pixels: %0d", pixel_count);
        $display("Completed frames: %0d", frame_count);
        $display("Coordinate errors: %0d", coordinate_errors);
    
        if (pixel_count == 2304 &&
            frame_count == 1 &&
            coordinate_errors == 0)
            $display("PASS: Complete 48x48 frame captured");
        else
            $error("FAIL: Incomplete frame or coordinate errors");
    
        $finish;
    end

endmodule
