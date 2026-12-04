// Integration netlist for LVS. Ports and hierarchy match hdl/gl.
// The public layout is an abstract, so the mask image is not in this netlist.
// Submit the normalized image with the design. Image sha256: e9183d9a79aad8a047b8e67981210d50b01fc75b1edba5bc32ba3d3ec4d5056d

module CF_ROM_SYNC_core__boot (
    vpwr,
    vgnd,
    vpb,
    vnb,
    DO,
    A,
    EN,
    CLK,
    RST,
    OE
);
    input vpwr;
    input vgnd;
    input vpb;
    input vnb;
    output [7:0] DO;
    input [9:0] A;
    input EN;
    input CLK;
    input RST;
    input OE;
endmodule

module CF_ROM_SYNC__boot (
    vpwr,
    vgnd,
    DO,
    A,
    EN,
    CLK,
    RST,
    OE
);
    input vpwr;
    input vgnd;
    output [7:0] DO;
    input [9:0] A;
    input EN;
    input CLK;
    input RST;
    input OE;
    CF_ROM_SYNC_core__boot u_core (
        .vpwr(vpwr),
        .vgnd(vgnd),
        .vpb(vpwr),
        .vnb(vgnd),
        .DO(DO),
        .A(A),
        .EN(EN),
        .CLK(CLK),
        .RST(RST),
        .OE(OE)
    );
endmodule
