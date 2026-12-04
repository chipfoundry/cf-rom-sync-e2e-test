# cf-rom-sync-e2e-test

End-to-end test project for tagged `CF_ROM_SYNC` images.

## Contents

- `rom/CF_ROM_SYNC__boot.rom` and `rom/CF_ROM_SYNC__boot.rom.sha256`: boot image, 1024 bytes (`boot.hex`).
- `rom/CF_ROM_SYNC__data1.rom` and `rom/CF_ROM_SYNC__data1.rom.sha256`: data image, 1024 bytes (`data1.hex`).
- `build/boot/`, `build/data1/`: tagged LEF, GDS, gate netlist, and timing views from `program_cf_rom_sync.py --variant-dir`.
- `build/CF_ROM_SYNC__*_sim.v` and `*_lvs.v`: programmed simulation and LVS models.
- `verilog/rtl/user_project_wrapper.v`: places `CF_ROM_SYNC__boot`, `CF_ROM_SYNC__data1`, and `CF_SRAM_1024x32`.
- `ip/CF_SRAM_1024x32/`: SRAM collateral copied from `CF_SRAM_1024x32` (LEF, GDS, behavioral and stub Verilog, one timing lib, license). The SRAM is 1024 words x 32 bits.
- `.cf/project.json`: project metadata (digital, sky130A).

## Self-test and testbench

The wrapper runs a self-test once after reset. It reads both ROMs at all 1024 addresses, writes `sram_pattern(a)` to every SRAM word, reads the words back, and raises `self_test_done`.

`verify/tb_user_project_wrapper.v` checks each ROM output against its hex file and each SRAM read-back against the pattern. Run it from the project root:

```bash
iverilog -g2005 -o build/tb verify/tb_user_project_wrapper.v \
  verilog/rtl/user_project_wrapper.v \
  build/CF_ROM_SYNC__boot_sim.v build/CF_ROM_SYNC__data1_sim.v \
  ip/CF_SRAM_1024x32/hdl/CF_SRAM_1024x32.v \
  ip/CF_SRAM_1024x32/hdl/beh_models/CF_SRAM_1024x32.tt_180V_25C.v
vvp -n build/tb
```

Expected output: `PASS: ROM images and SRAM read-back confirmed`. Each ROM and the SRAM report 1024 of 1024 matches. A copy of the boot model with one byte changed reports 1 mismatch and `FAIL`.

The simulation uses the programmed `*_sim.v` models, not the empty GL stubs. It runs without `USE_POWER_PINS`; the SRAM model needs valid supply inputs, so power-pin simulation needs a testbench that drives `vccd1` and `vssd1`.

## Images

Both images are test patterns, not real firmware. `boot.hex` is `(7*i + 3) & 0xFF`. `data1.hex` alternates `0xA5` and `0x5A`.

## Not included yet

- The Caravel `user_project_wrapper` hardening (LEF/GDS/netlist for the full project). `cf precheck` needs the full layout, so this directory alone will not pass a precheck.
- Pad wiring. The macros are driven by the internal self-test sequencer, not by Caravel pads. The scan and test inputs of the SRAM are tied low (per the CF_SRAM integration doc).
- The SRAM's full timing and power collateral for the hardening run. Only one timing lib is copied here.

## Checks

- `cf push` uploads `rom/` (SFTP, `--https`) and `cf push --remote` requires the images to be committed.
- `cf precheck` runs the ROM Image check: each `CF_ROM_SYNC__<tag>` instance needs `rom/CF_ROM_SYNC__<tag>.rom`, and every image needs a cell using it.

## IP model

This project uses the public abstracts (`ip/CF_SRAM_1024x32/`, and the `CF_ROM_SYNC` views under `build/`). The full geometry lives only in the vault and is substituted at tapeout.

Tagged ROMs (`CF_ROM_SYNC__<tag>`) map to `rom/CF_ROM_SYNC__<tag>.rom` at transfer. They don't need their own vault manifest entries. The source docs are:

- `chipignite-ip/chipfoundry-ip-packager/REQUIREMENTS.md` and `RELEASE.md`
- `chipignite-platform/tapeout-tools/docs/foundry-delivery/commercial-ip-merge.md`
- `chipignite-platform/tapeout-tools/docs/infineon-ip-packager/SROM_PROGRAM.md`
