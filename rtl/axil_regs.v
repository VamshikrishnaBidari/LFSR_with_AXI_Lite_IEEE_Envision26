
// Module: axil_regs — AXI-Lite Slave register bank

// Register Map (4-byte aligned):
//   0x00  start_reg  (R/W, 1-bit)  — write 1 to start
//   0x04  stop_reg   (R/W, 1-bit)  — write 1 to stop
//   0x08  seed_reg   (R/W, 8-bit)  — LFSR seed value
//   0x0C  taps_reg   (R/W, 8-bit)  — feedback taps
//   0x10  lfsr_val   (R/O, 8-bit)  — current LFSR output

module axil_regs #(
    parameter ADDR_W = 5,
    parameter DATA_W = 32
)(
    input                    aclk,
    input                    aresetn,

    // Write Address
    input  [ADDR_W-1:0]     s_axi_awaddr,
    input                    s_axi_awvalid,
    output reg               s_axi_awready,

    // Write Data
    input  [DATA_W-1:0]     s_axi_wdata,
    input                    s_axi_wvalid,
    output reg               s_axi_wready,

    // Write Response
    output reg [1:0]         s_axi_bresp,
    output reg               s_axi_bvalid,
    input                    s_axi_bready,

    // Read Address
    input  [ADDR_W-1:0]     s_axi_araddr,
    input                    s_axi_arvalid,
    output reg               s_axi_arready,

    // Read Data
    output reg [DATA_W-1:0] s_axi_rdata,
    output reg [1:0]         s_axi_rresp,
    output reg               s_axi_rvalid,
    input                    s_axi_rready,

    // To/from LFSR core
    output reg               start_reg,
    output reg               stop_reg,
    output reg [7:0]         seed_reg,
    output reg [7:0]         taps_reg,
    input      [7:0]         lfsr_val
);

    // Write Logic
    always @(posedge aclk) begin
        if (!aresetn) begin
            start_reg     <= 0;
            stop_reg      <= 0;
            seed_reg      <= 8'h00;
            taps_reg      <= 8'hE1;   // default polynomial
            s_axi_awready <= 0;
            s_axi_wready  <= 0;
            s_axi_bvalid  <= 0;
            s_axi_bresp   <= 2'b00;
        end else begin
            // Accept write when both channels valid
            if (s_axi_awvalid && s_axi_wvalid && !s_axi_bvalid) begin
                s_axi_awready <= 1;
                s_axi_wready  <= 1;
                s_axi_bvalid  <= 1;
                s_axi_bresp   <= 2'b00;
                case (s_axi_awaddr[4:2])
                    3'd0: start_reg <= s_axi_wdata[0];
                    3'd1: stop_reg  <= s_axi_wdata[0];
                    3'd2: seed_reg  <= s_axi_wdata[7:0];
                    3'd3: taps_reg  <= s_axi_wdata[7:0];
                endcase
            end else begin
                s_axi_awready <= 0;
                s_axi_wready  <= 0;
            end

            if (s_axi_bvalid && s_axi_bready)
                s_axi_bvalid <= 0;
        end
    end

    // Read Logic 
    always @(posedge aclk) begin
        if (!aresetn) begin
            s_axi_arready <= 0;
            s_axi_rvalid  <= 0;
            s_axi_rresp   <= 2'b00;
            s_axi_rdata   <= 0;
        end else begin
            if (s_axi_arvalid && !s_axi_rvalid) begin
                s_axi_arready <= 1;
                s_axi_rvalid  <= 1;
                s_axi_rresp   <= 2'b00;
                case (s_axi_araddr[4:2])
                    3'd0:    s_axi_rdata <= {31'b0, start_reg};
                    3'd1:    s_axi_rdata <= {31'b0, stop_reg};
                    3'd2:    s_axi_rdata <= {24'b0, seed_reg};
                    3'd3:    s_axi_rdata <= {24'b0, taps_reg};
                    3'd4:    s_axi_rdata <= {24'b0, lfsr_val};
                    default: s_axi_rdata <= 32'h0;
                endcase
            end else begin
                s_axi_arready <= 0;
            end

            if (s_axi_rvalid && s_axi_rready)
                s_axi_rvalid <= 0;
        end
    end

endmodule
