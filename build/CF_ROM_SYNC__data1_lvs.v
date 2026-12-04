// Integration netlist for LVS. Ports and hierarchy match hdl/gl.
// The public layout is an abstract, so the mask image is not in this netlist.
// Submit the normalized image with the design. Image sha256: 46a7c6d812ccf85d9a09ed4b7acdeb1dfc94cd18cb48e5e5e5b8e6f2f408f0e7

module CF_ROM_SYNC_core__data1 (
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

module CF_ROM_SYNC__data1 (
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
    CF_ROM_SYNC_core__data1 u_core (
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
