// Testbench: confirms the programmed ROM images and the SRAM read-back.
//
// Run from the project root (the hex files are read relative to it):
//   iverilog -g2005 -o build/tb verify/tb_user_project_wrapper.v \
//     verilog/rtl/user_project_wrapper.v \
//     build/CF_ROM_SYNC__boot_sim.v build/CF_ROM_SYNC__data1_sim.v \
//     ip/CF_SRAM_1024x32/hdl/CF_SRAM_1024x32.v \
//     ip/CF_SRAM_1024x32/hdl/beh_models/CF_SRAM_1024x32.tt_180V_25C.v
//   vvp -n build/tb
//
// Checks, for every address 0..1023:
//   * boot ROM output equals boot.hex[addr]
//   * data1 ROM output equals data1.hex[addr]
//   * SRAM read-back equals sram_pattern(addr) written in the write phase
// Also confirms the two images differ, so a swapped image cannot pass.

`timescale 1ns / 1ps

module tb_user_project_wrapper;

    reg  clk = 1'b0;
    reg  rst = 1'b1;
    wire done;

    user_project_wrapper dut (
        .wb_clk_i       (clk),
        .wb_rst_i       (rst),
        .self_test_done (done)
    );

    always #5 clk = ~clk;

    // Expected images, one byte per line in address order.
    reg [7:0] boot_exp [0:1023];
    reg [7:0] data_exp [0:1023];

    // Phase/address sampled at each rising edge (pre-edge values).
    reg [1:0] ph_d;
    reg [9:0] a_d;
    reg       valid_d;

    integer rom_ok_boot, rom_bad_boot;
    integer rom_ok_data, rom_bad_data;
    integer sram_ok, sram_bad;
    integer image_diff;
    integer i;

    localparam [1:0] PH_ROM = 2'd0, PH_WR = 2'd1, PH_RD = 2'd2, PH_DONE = 2'd3;

    function [31:0] sram_pattern(input [9:0] a);
        sram_pattern = 32'hA5A5_0000 ^ {22'd0, a};
    endfunction

    always @(posedge clk) begin
        ph_d    <= dut.phase;
        a_d     <= dut.addr;
        valid_d <= !rst && (dut.phase != PH_DONE);
    end

    // Check outputs on the falling edge, after the edge that updated them.
    always @(negedge clk) begin
        if (valid_d) begin
            case (ph_d)
                PH_ROM: begin
                    if (dut.boot_do === boot_exp[a_d]) rom_ok_boot = rom_ok_boot + 1;
                    else rom_bad_boot = rom_bad_boot + 1;
                    if (dut.data1_do === data_exp[a_d]) rom_ok_data = rom_ok_data + 1;
                    else rom_bad_data = rom_bad_data + 1;
                end
                PH_RD: begin
                    if (dut.sram_do === sram_pattern(a_d)) sram_ok = sram_ok + 1;
                    else sram_bad = sram_bad + 1;
                end
                default: ;
            endcase
        end
    end

    initial begin
        rom_ok_boot = 0; rom_bad_boot = 0;
        rom_ok_data = 0; rom_bad_data = 0;
        sram_ok = 0;     sram_bad = 0;
        image_diff = 0;

        $readmemh("boot.hex",  boot_exp);
        $readmemh("data1.hex", data_exp);
        for (i = 0; i < 1024; i = i + 1)
            if (boot_exp[i] !== data_exp[i]) image_diff = image_diff + 1;

        // Hold reset for a few edges, then release.
        repeat (3) @(posedge clk);
        #1 rst = 1'b0;

        // Wait for the sequencer to finish (3 phases x 1024 cycles).
        begin : wait_done
            integer guard;
            guard = 0;
            while (!done && guard < 10000) begin
                @(posedge clk);
                guard = guard + 1;
            end
            if (!done) begin
                $display("FAIL: self-test did not finish within 10000 cycles");
                $finish;
            end
        end
        // Let the last read-phase check at the negedge complete.
        repeat (2) @(posedge clk);

        $display("boot ROM  : %0d match, %0d mismatch (of 1024)", rom_ok_boot, rom_bad_boot);
        $display("data1 ROM : %0d match, %0d mismatch (of 1024)", rom_ok_data, rom_bad_data);
        $display("SRAM      : %0d match, %0d mismatch (of 1024)", sram_ok, sram_bad);
        $display("images differ at %0d of 1024 addresses", image_diff);

        if (rom_ok_boot == 1024 && rom_bad_boot == 0 &&
            rom_ok_data == 1024 && rom_bad_data == 0 &&
            sram_ok == 1024     && sram_bad == 0 &&
            image_diff > 0) begin
            $display("PASS: ROM images and SRAM read-back confirmed");
        end else begin
            $display("FAIL");
        end
        $finish;
    end

endmodule
