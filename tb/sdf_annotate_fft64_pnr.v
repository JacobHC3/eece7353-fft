module sdf_annotate_fft64_pnr;
    initial $sdf_annotate("../pnr/out/fft64_top_pnr.sdf", tb_fft64_top.dut, , "sdf_annotate_pnr.log", "MAXIMUM");
endmodule
