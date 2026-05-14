`timescale 1ns / 1ps

module lfsr_tb;

    // ---- Clock & Reset ----
    reg         aclk = 0;
    reg         aresetn = 0;
    always #5 aclk = ~aclk;       // 100 MHz clock

    // ---- AXI-Lite Signals ----
    reg  [4:0]  s_axi_awaddr  = 0;
    reg         s_axi_awvalid = 0;
    wire        s_axi_awready;
    reg  [31:0] s_axi_wdata   = 0;
    reg         s_axi_wvalid  = 0;
    wire        s_axi_wready;
    wire [1:0]  s_axi_bresp;
    wire        s_axi_bvalid;
    reg         s_axi_bready  = 1;
    reg  [4:0]  s_axi_araddr  = 0;
    reg         s_axi_arvalid = 0;
    wire        s_axi_arready;
    wire [31:0] s_axi_rdata;
    wire [1:0]  s_axi_rresp;
    wire        s_axi_rvalid;
    reg         s_axi_rready  = 1;

    // ---- DUT ----
    top_module dut (
        .aclk(aclk), .aresetn(aresetn),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),   .s_axi_wvalid(s_axi_wvalid),   .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp),   .s_axi_bvalid(s_axi_bvalid),   .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata),   .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready)
    );

    integer fd, i;

    initial begin
        // =====================
        // 1. RESET
        // =====================
        #50;
        aresetn = 1;
        #20;

        // =====================
        // 2. WRITE SEED = 0xA5   (address 0x08)
        // =====================
        @(posedge aclk);
        s_axi_awaddr  = 5'h08;
        s_axi_wdata   = 32'hA5;
        s_axi_awvalid = 1;
        s_axi_wvalid  = 1;
        @(posedge aclk);           // slave sees valid
        @(posedge aclk);           // handshake completes
        s_axi_awvalid = 0;
        s_axi_wvalid  = 0;
        @(posedge aclk);

        // =====================
        // 3. WRITE TAPS = 0xE1   (address 0x0C)
        // =====================
        @(posedge aclk);
        s_axi_awaddr  = 5'h0C;
        s_axi_wdata   = 32'hE1;
        s_axi_awvalid = 1;
        s_axi_wvalid  = 1;
        @(posedge aclk);
        @(posedge aclk);
        s_axi_awvalid = 0;
        s_axi_wvalid  = 0;
        @(posedge aclk);

        // =====================
        // 4. CLEAR STOP = 0      (address 0x04)
        // =====================
        @(posedge aclk);
        s_axi_awaddr  = 5'h04;
        s_axi_wdata   = 32'h00;
        s_axi_awvalid = 1;
        s_axi_wvalid  = 1;
        @(posedge aclk);
        @(posedge aclk);
        s_axi_awvalid = 0;
        s_axi_wvalid  = 0;
        @(posedge aclk);

        // =====================
        // 5. WRITE START = 1     (address 0x00)
        // =====================
        @(posedge aclk);
        s_axi_awaddr  = 5'h00;
        s_axi_wdata   = 32'h01;
        s_axi_awvalid = 1;
        s_axi_wvalid  = 1;
        @(posedge aclk);
        @(posedge aclk);
        s_axi_awvalid = 0;
        s_axi_wvalid  = 0;
        @(posedge aclk);

        // =====================
        // 6. WAIT FOR LFSR TO START
        // =====================
        #50;

        // =====================
        // 7. DUMP 255 VALUES TO HEX FILE
        // =====================
        
        // Open a new file named "lfsr_output.hex" in write mode ("w").
        // 'fd' (file descriptor) gets a unique integer ID pointing to this file.
        fd = $fopen("lfsr_output.hex", "w");
        
        // Write the configuration header to the top of the file.
        // \n creates a new line. We use # so the python script knows it's a comment/header.
        $fwrite(fd, "# SEED=A5\n");
        $fwrite(fd, "# TAPS=E1\n");

        // Loop 255 times to capture 255 random numbers (a full 8-bit LFSR cycle)
        for (i = 0; i < 255; i = i + 1) begin
            
            // Format the current LFSR value (dut.lfsr_val) as a 2-digit Hexadecimal string ("%02X")
            // Write it to the file, followed by a new line (\n)
            $fwrite(fd, "%02X\n", dut.lfsr_val);
            
            // Wait for the next clock rising edge so the LFSR shifts to its next value
            @(posedge aclk);
        end

        // Close the file so the operating system saves it properly
        $fclose(fd);
        $display("Done! Wrote 255 values to lfsr_output.hex");
        $finish;
    end

endmodule
