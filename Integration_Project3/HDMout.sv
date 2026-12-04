module HDMout
    import HDMI_info::*;
(
    input logic pixel_clk,

    // Motion analysis results from CoordinateCDC
    input logic [5:0] display_x,
    input logic [5:0] display_y,
    input logic display_movement,
    input logic display_valid,

    // Frame buffer
    output logic [ADDR_BITS-1:0] read_addr,
    input logic [PIXEL_BITS-1:0] read_data,

    // HDMI output
    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue,
    output logic hsync,
    output logic vsync,
    output logic de
);

    // 640 x 480 VGA timing
    localparam int SCREEN_W = 640;
    localparam int SCREEN_H = 480;
    localparam int H_TOTAL = 800;
    localparam int V_TOTAL = 525;

    // Crosshair settings
    localparam int CROSS_SIZE = 10;
    localparam int CROSS_THICKNESS = 1;

    // Current display coordinates
    logic [9:0] x = 0;
    logic [9:0] y = 0;

    logic [9:0] next_x;
    logic [9:0] next_y;
    logic image_on;
    logic image_valid = 0;

    logic [23:0] pix;

    // Crosshair signals
    logic [9:0] cross_x;
    logic [9:0] cross_y;

    logic [9:0] dx;
    logic [9:0] dy;

    logic crosshair_on;

    // Hold analysis results for one HDMI frame
    logic [5:0] overlay_x = 0;
    logic [5:0] overlay_y = 0;
    logic overlay_movement = 0;
    logic overlay_valid = 0;

    // ==================================================
    // 1. HDMI display counters
    // ==================================================

    always_ff @(posedge pixel_clk) begin
        if (x == H_TOTAL-1) begin
            x <= 0;

            if (y == V_TOTAL-1)
                y <= 0;
            else
                y <= y + 1'b1;
        end
        else
            x <= x + 1'b1;
    end

    // ==================================================
    // 2. Frame buffer read address
    // ==================================================

    always_comb begin
        next_x = x + 1'b1;
        next_y = y;

        if (x == H_TOTAL-1) begin
            next_x = 0;

            if (y == V_TOTAL-1)
                next_y = 0;
            else
                next_y = y + 1'b1;
        end

        read_addr = '0;
        image_on = 1'b0;

        if (next_x < SCREEN_W &&
            next_y < SCREEN_H) begin

            if (EXPAND) begin
                read_addr =
                    (next_y * ROWS / SCREEN_H) * COLS
                    + (next_x * COLS / SCREEN_W);

                image_on = 1'b1;
            end

            else if (next_x < COLS &&
                     next_y < ROWS) begin

                read_addr = next_y * COLS + next_x;
                image_on = 1'b1;
            end
        end
    end

    always_ff @(posedge pixel_clk)
        image_valid <= image_on;

    // Convert frame buffer data to RGB
    assign pix = COLOR ?
                 24'(read_data) :
                 {3{8'(read_data)}};

    // ==================================================
    // 3. Update overlay once per HDMI frame
    // ==================================================

    always_ff @(posedge pixel_clk) begin

        if (!display_valid)
            overlay_valid <= 0;

        else if (x == H_TOTAL-1 &&
                 y == V_TOTAL-1) begin

            overlay_x <= display_x;
            overlay_y <= display_y;
            overlay_movement <= display_movement;
            overlay_valid <= 1;
        end
    end

    // ==================================================
    // 4. Crosshair coordinate calculation
    // ==================================================

    always_comb begin

        // Convert camera coordinates to screen coordinates
        if (EXPAND) begin
            cross_x =
                ((2 * overlay_x + 1) * SCREEN_W)
                / (2 * COLS);

            cross_y =
                ((2 * overlay_y + 1) * SCREEN_H)
                / (2 * ROWS);
        end
        else begin
            cross_x = overlay_x;
            cross_y = overlay_y;
        end

        // Absolute horizontal distance
        if (x >= cross_x)
            dx = x - cross_x;
        else
            dx = cross_x - x;

        // Absolute vertical distance
        if (y >= cross_y)
            dy = y - cross_y;
        else
            dy = cross_y - y;

        // Draw horizontal and vertical lines
        crosshair_on =
            overlay_valid &&
            (overlay_x < COLS) &&
            (overlay_y < ROWS) &&
            (
                ((dx <= CROSS_SIZE) &&
                 (dy <= CROSS_THICKNESS))
                ||
                ((dy <= CROSS_SIZE) &&
                 (dx <= CROSS_THICKNESS))
            );
    end

    // ==================================================
    // 5. RGB output with crosshair overlay
    // ==================================================

    always_comb begin

        red   = 0;
        green = 0;
        blue  = 0;

        if (de && image_valid) begin

            if (crosshair_on) begin

                if (overlay_movement) begin

                    // Red: movement detected
                    red   = 8'hFF;
                    green = 8'h00;
                    blue  = 8'h00;

                end
                else begin

                    // Green: no movement
                    red   = 8'h00;
                    green = 8'hFF;
                    blue  = 8'h00;

                end

            end
            else begin

                // Original camera image
                red   = pix[23:16];
                green = pix[15:8];
                blue  = pix[7:0];

            end
        end
    end

    // ==================================================
    // 6. VGA synchronization
    // ==================================================

    assign de = (x < SCREEN_W && y < SCREEN_H);

    assign hsync = ~((x >= 656) && (x < 752));
    assign vsync = ~((y >= 490) && (y < 492));

endmodule