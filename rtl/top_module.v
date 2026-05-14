// ============================================================
// Module: top_module — Connects axil_regs + lfsr_core
//
// Controller: rising-edge of start_reg loads seed,
//             then enables shifting until stop_reg goes high.
// ============================================================
module top_module (
    input         aclk,
    input         aresetn,

    // AXI-Lite Slave Interface
    input  [4:0]  s_axi_awaddr,
    input         s_axi_awvalid,
    output        s_axi_awready,

    input  [31:0] s_axi_wdata,
    input         s_axi_wvalid,
    output        s_axi_wready,

    output [1:0]  s_axi_bresp,
    output        s_axi_bvalid,
    input         s_axi_bready,

    input  [4:0]  s_axi_araddr,
    input         s_axi_arvalid,
    output        s_axi_arready,

    output [31:0] s_axi_rdata,
    output [1:0]  s_axi_rresp,
    output        s_axi_rvalid,
    input         s_axi_rready
);

    // Wires between register bank and LFSR core
    wire        start_reg;
    wire        stop_reg;
    wire [7:0]  seed_reg;
    wire [7:0]  taps_reg;
    wire [7:0]  lfsr_val;

    // ---- Controller: start/stop → load/enable ----
    reg  start_prev;
    wire start_pulse = start_reg & ~start_prev;

    reg  running;
    reg  load_d;          // 1-cycle delayed load for enable gating

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin
            start_prev <= 0;
            running    <= 0;
            load_d     <= 0;
        end else begin
            start_prev <= start_reg;
            load_d     <= start_pulse;

            if (start_pulse)
                running <= 1;
            else if (stop_reg)
                running <= 0;
        end
    end

    wire load   = start_pulse;              // load seed for 1 cycle
    wire enable = running & ~load & ~load_d; // shift after load settles

    // ---- Instantiate register bank ----
    axil_regs #(
        .ADDR_W(5),
        .DATA_W(32)
    ) u_regs (
        .aclk           (aclk),
        .aresetn        (aresetn),
        .s_axi_awaddr   (s_axi_awaddr),
        .s_axi_awvalid  (s_axi_awvalid),
        .s_axi_awready  (s_axi_awready),
        .s_axi_wdata    (s_axi_wdata),
        .s_axi_wvalid   (s_axi_wvalid),
        .s_axi_wready   (s_axi_wready),
        .s_axi_bresp    (s_axi_bresp),
        .s_axi_bvalid   (s_axi_bvalid),
        .s_axi_bready   (s_axi_bready),
        .s_axi_araddr   (s_axi_araddr),
        .s_axi_arvalid  (s_axi_arvalid),
        .s_axi_arready  (s_axi_arready),
        .s_axi_rdata    (s_axi_rdata),
        .s_axi_rresp    (s_axi_rresp),
        .s_axi_rvalid   (s_axi_rvalid),
        .s_axi_rready   (s_axi_rready),
        .start_reg      (start_reg),
        .stop_reg       (stop_reg),
        .seed_reg       (seed_reg),
        .taps_reg       (taps_reg),
        .lfsr_val       (lfsr_val)
    );

    // ---- Instantiate LFSR core ----
    lfsr_core u_lfsr (
        .clk      (aclk),
        .rst_n    (aresetn),
        .enable   (enable),
        .load     (load),
        .seed_in  (seed_reg),
        .taps     (taps_reg),
        .lfsr_out (lfsr_val)
    );

endmodule
