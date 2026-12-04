// End-to-end test wrapper: two tagged CF_ROM_SYNC instances and one
// CF_SRAM_1024x32 (ip/CF_SRAM_1024x32).
//
// Each tag selects its own image: rom/CF_ROM_SYNC__boot.rom and
// rom/CF_ROM_SYNC__data1.rom. Do not rename the cells by hand.
//
// Self-test sequencer (starts on reset release, runs once):
//   1. ROM read: addresses 0..1023 are read from both ROMs.
//   2. SRAM write: word a gets sram_pattern(a).
//   3. SRAM read: word a is read back.
//   then self_test_done is raised and the sequencer stops.
// The testbench compares the ROM outputs with the image files and the SRAM
// read-back with sram_pattern. Pad wiring is not included yet.
//
// Power: with USE_POWER_PINS, the macros connect to vccd1/vssd1 per the
// CF_ROM_SYNC and CF_SRAM integration docs. Without it (functional simulation)
// the macro supplies come from the model defaults.

module user_project_wrapper (
`ifdef USE_POWER_PINS
    inout vccd1,
    inout vssd1,
`endif
    input  wire wb_clk_i,
    input  wire wb_rst_i,
    output wire self_test_done
);

    // ------------------------------------------------------------------
    // Self-test sequencer
    // ------------------------------------------------------------------
    localparam [1:0] PH_ROM = 2'd0, PH_WR = 2'd1, PH_RD = 2'd2, PH_DONE = 2'd3;

    reg  [1:0]  phase;
    reg  [10:0] cnt;             // 0..1023 within a phase; 1024 = phase end
    wire [9:0]  addr = cnt[9:0];

    always @(posedge wb_clk_i) begin
        if (wb_rst_i) begin
            phase <= PH_ROM;
            cnt   <= 11'd0;
        end else if (phase != PH_DONE) begin
            if (cnt == 11'd1023) begin
                cnt   <= 11'd0;
                phase <= phase + 2'd1;
            end else begin
                cnt <= cnt + 11'd1;
            end
        end
    end

    assign self_test_done = (phase == PH_DONE);

    // Pattern written to SRAM word a and expected back on read.
    function [31:0] sram_pattern(input [9:0] a);
        sram_pattern = 32'hA5A5_0000 ^ {22'd0, a};
    endfunction

    wire sram_wr = (phase == PH_WR);
    wire sram_rd = (phase == PH_RD);

    // ------------------------------------------------------------------
    // Boot ROM: image rom/CF_ROM_SYNC__boot.rom
    // ------------------------------------------------------------------
    wire [7:0] boot_do;
    CF_ROM_SYNC__boot u_rom_boot (
`ifdef USE_POWER_PINS
        .vpwr(vccd1),
        .vgnd(vssd1),
`endif
        .DO  (boot_do),
        .A   (addr),
        .EN  (1'b1),
        .CLK (wb_clk_i),
        .RST (wb_rst_i),
        .OE  (1'b1)
    );

    // ------------------------------------------------------------------
    // Data ROM: image rom/CF_ROM_SYNC__data1.rom
    // ------------------------------------------------------------------
    wire [7:0] data1_do;
    CF_ROM_SYNC__data1 u_rom_data1 (
`ifdef USE_POWER_PINS
        .vpwr(vccd1),
        .vgnd(vssd1),
`endif
        .DO  (data1_do),
        .A   (addr),
        .EN  (1'b1),
        .CLK (wb_clk_i),
        .RST (wb_rst_i),
        .OE  (1'b1)
    );

    // ------------------------------------------------------------------
    // SRAM: CF_SRAM_1024x32 (1024 x 32, single port, flow-through read).
    // Active mode per the CF_SRAM integration doc: WLOFF=0, WLBI=0, TM=0,
    // SM=0, scan inputs tied low. Power switch not used, so vpwrac and
    // vpwrpc are held at logic 1 (tied to the array supply). vpwrm, vpwra,
    // and vpwrp are 1.8 V; vpb is the highest supply; vnb is ground.
    // ------------------------------------------------------------------
    wire [31:0] sram_do;
    wire        sram_scan_out;
    CF_SRAM_1024x32 u_sram (
`ifdef USE_POWER_PINS
        .vpwrm  (vccd1),
        .vpwra  (vccd1),
        .vpwrp  (vccd1),
        .vpwrac (vccd1),
        .vpwrpc (vccd1),
        .vgnd   (vssd1),
        .vpb    (vccd1),
        .vnb    (vssd1),
`else
        .vpwrac (1'b1),
        .vpwrpc (1'b1),
`endif
        .DO        (sram_do),
        .ScanOutCC (sram_scan_out),
        .AD        (addr),
        .BEN       (32'hFFFF_FFFF),
        .CLKin     (wb_clk_i),
        .DI        (sram_pattern(addr)),
        .EN        (sram_wr | sram_rd),
        .R_WB      (~sram_wr),
        .ScanInCC  (1'b0),
        .ScanInDL  (1'b0),
        .ScanInDR  (1'b0),
        .SM        (1'b0),
        .TM        (1'b0),
        .WLBI      (1'b0),
        .WLOFF     (1'b0)
    );

endmodule
