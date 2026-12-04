module hdmi_top
    import HDMI_info::*;
(
    input logic clk,
    input logic reset,

    // Camera circuit inputs
    input logic csync,
    input logic vsync,
    input logic vauxp0,
    input logic vauxn0,

    // HDMI outputs
    output logic hdmi_clk_p,
    output logic hdmi_clk_n,
    output logic [2:0] hdmi_tx_p,
    output logic [2:0] hdmi_tx_n
);

    // System clock buffering
    logic clk_ibuf;
    logic sys_clk;
    
    IBUF sys_clk_ibuf (
        .I(clk),
        .O(clk_ibuf)
    );
    
    BUFG sys_clk_bufg (
        .I(clk_ibuf),
        .O(sys_clk)
    );
    
    // Synchronize the external reset button
    (* ASYNC_REG = "TRUE" *) logic reset_meta = 1'b1;
    (* ASYNC_REG = "TRUE" *) logic reset_sync = 1'b1;
    
    always_ff @(posedge sys_clk) begin
        reset_meta <= reset;
        reset_sync <= reset_meta;
    end


    // 1. HDMI Pixel Clock

    logic pixel_clk;
    logic pix_locked;
    

    clk_wiz_0 pix_pll (
        .clk_in1(sys_clk),
        .clk_out1(pixel_clk),
        .locked(pix_locked)
    );
    
    // Reset synchronization for the pixel clock domain
    logic pixel_reset_request;
    
    (* ASYNC_REG = "TRUE" *) logic pixel_reset_meta = 1'b1;
    (* ASYNC_REG = "TRUE" *) logic pixel_reset_sync = 1'b1;
    
    assign pixel_reset_request = reset_sync | ~pix_locked;
    
    always_ff @(posedge pixel_clk or posedge pixel_reset_request) begin
        if (pixel_reset_request) begin
            pixel_reset_meta <= 1'b1;
            pixel_reset_sync <= 1'b1;
        end
        else begin
            pixel_reset_meta <= 1'b0;
            pixel_reset_sync <= pixel_reset_meta;
        end
    end
    

    // 2. XADC Capture

    logic [11:0] adc_sample;
    logic adc_valid;

    xadc_capture adc_capture (
        .clk(sys_clk),
        .vauxp0(vauxp0),
        .vauxn0(vauxn0),
        .sample(adc_sample),
        .sample_valid(adc_valid)
    );

    // 3. Video Capture Controller

    logic [7:0] pixel_value;
    logic [5:0] pixel_x;
    logic [5:0] pixel_y;
    logic pixel_valid;
    logic frame_end;

    VideoCaptureController #(
        .COLS(48),
        .ROWS(48),
        .START_DELAY(1050),
        .WINDOW_END(6050),
        .SKIP_LINES(0),
        .USE_VSYNC(1'b0),
        .FRAME_WAIT_CYCLES(9700000)
    ) video_capture (
        .clk(sys_clk),
        .reset(reset_sync),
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
    
    
    // 3.1 Motion Analysis
    logic [5:0] darkest_x;
    logic [5:0] darkest_y;
    logic darkest_valid;
    logic movement_detected;
    
    MotionAnalysisTopLevel #(
        .THRESHOLD(5)
    ) motion_analysis (
        .clk(sys_clk),
        .reset(reset_sync),
    
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .frame_end(frame_end),
    
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .movement_detected(movement_detected)
    );
    
    // 3.2 Coordinate Clock Domain Crossing

    logic [5:0] display_x;
    logic [5:0] display_y;
    logic display_movement;
    logic display_valid;
    
    CoordinateCDC coordinate_cdc (
        .sys_clk(sys_clk),
        .pixel_clk(pixel_clk),
    
        .sys_reset(reset_sync),
        .pixel_reset(pixel_reset_sync),
    
        .darkest_x(darkest_x),
        .darkest_y(darkest_y),
        .darkest_valid(darkest_valid),
        .movement_detected(movement_detected),
    
        .display_x(display_x),
        .display_y(display_y),
        .display_movement(display_movement),
        .display_valid(display_valid)
    );

    // 4. Camera Frame Writer

    logic write_enable;
    logic [ADDR_BITS-1:0] write_addr;
    logic [PIXEL_BITS-1:0] write_data;

    CameraFrameWriter camera_writer (
        .pixel_value(pixel_value),
        .pixel_x(pixel_x),
        .pixel_y(pixel_y),
        .pixel_valid(pixel_valid),
        .write_enable(write_enable),
        .write_addr(write_addr),
        .write_data(write_data)
    );


    // 5. Frame Buffer

    logic [ADDR_BITS-1:0] read_addr;
    logic [PIXEL_BITS-1:0] read_data;

    HDMI_data frame_buffer (
        .clka(sys_clk),
        .ena(1'b1),
        .wea(write_enable && !reset_sync),
        .addra(write_addr),
        .dina(write_data),

        .clkb(pixel_clk),
        .addrb(read_addr),
        .doutb(read_data)
    );


    // 6. HDMI Display Controller

    logic [7:0] red;
    logic [7:0] green;
    logic [7:0] blue;

    logic hdmi_hsync;
    logic hdmi_vsync;
    logic de;

    HDMout to_display (
        .pixel_clk(pixel_clk),
    
        // Motion analysis results
        .display_x(display_x),
        .display_y(display_y),
        .display_movement(display_movement),
        .display_valid(display_valid),
    
        // Frame buffer
        .read_addr(read_addr),
        .read_data(read_data),
    
        // HDMI output
        .red(red),
        .green(green),
        .blue(blue),
        .hsync(hdmi_hsync),
        .vsync(hdmi_vsync),
        .de(de)
    );


    // 7. HDMI Output

    rgb2dvi #(
        .kClkPrimitive("MMCM"),
        .kClkRange(5)
    ) hdmi_tx (
        .TMDS_Clk_p(hdmi_clk_p),
        .TMDS_Clk_n(hdmi_clk_n),
        .TMDS_Data_p(hdmi_tx_p),
        .TMDS_Data_n(hdmi_tx_n),

        .aRst(~pix_locked),
        .aRst_n(1'b1),

        .vid_pData({red, green, blue}),
        .vid_pVDE(de),
        .vid_pHSync(hdmi_hsync),
        .vid_pVSync(hdmi_vsync),

        .PixelClk(pixel_clk),
        .SerialClk(1'b0)
    );

endmodule