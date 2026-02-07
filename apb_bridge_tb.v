`include "apb_master.v"
`include "apb_slave.v"
`include "apb_bridge_2_8.v"



module apb_bridge_tb();

    reg pclk;
    reg prstn;
    wire [31:0] paddr_m1, pwdata_m1, prdata_m1;
    wire pwrite_m1, psel_m1, penable_m1, pready_m1, req_m1, gnt_m1;
    wire [31:0] paddr_m2, pwdata_m2, prdata_m2;
    wire pwrite_m2, psel_m2, penable_m2, pready_m2, req_m2, gnt_m2;

    reg [31:0] read_data_m1;
    reg [31:0] read_data_m2;

    apb_bridge_2_8 dut (.pclk(pclk), .prstn(prstn));

    // Clock generation
    initial begin
        pclk = 0;
        forever #5 pclk = ~pclk;
    end

    // Reset generation and test sequence
    initial begin
        prstn = 0;
        #15;
        prstn = 1;
        #10;

        // Example transactions:

        // Master 1 writes to Slave 0 (addr 0x00000004)
        dut.master1.write_trans(32'h0000_0004, 32'hDEADBEEF);
        $display("M1: Written DEADBEEF to addr 0x00000004");
        #10;

        // Master 1 reads from Slave 0
        
        dut.master1.read_trans(32'h0000_0004, read_data_m1);
        $display("M1: Read data 0x%h from addr 0x00000004", read_data_m1);
        #10;

        // Master 2 writes to Slave 7 (addr 0x01C00008)
        
        dut.master2.write_trans(32'h01C0_0008, 32'hCAFEF00D);
        $display("M2: Written CAFEF00D to addr 0x01C00008");
        #10;

        // Master 1 reads from Slave 0
        
        dut.master1.read_trans(32'h0000_0004, read_data_m1);
        $display("M1: Read data 0x%h from addr 0x00000004", read_data_m1);
        #10;

        // Master 2 reads from Slave 7
        
        dut.master2.read_trans(32'h01C0_0008, read_data_m2);
        $display("M2: Read data 0x%h from addr 0x01C00008", read_data_m2);
        #10;

        // Master 1 writes to Slave 1 (addr 0x00400000)
        dut.master1.write_trans(32'h0040_0000, 32'h12345678);
        $display("M1: Written 0x12345678 to addr 0x00400000");
        #10;

        // Master 2 writes to Slave 1 (will contend with M1 if ongoing, arbiter handles it)
        dut.master2.read_trans(32'h0040_0000, read_data_m2);
        $display("M2: Read data 0x%h from addr 0x00400000", read_data_m2); // Should read 0x12345678 if M1 finished

        #100;
        $finish;
    end

    // Monitor the bus activity
    initial begin
        $monitor("Time: %t| M1 Req/Gnt: %b/%b | M2 Req/Gnt: %b/%b | PSEL: %b, PENABLE: %b, PWRITE: %b, PADDR: 0x%h, PWDATA: 0x%h, PREADY: %b, PRDATA: 0x%h",
                 $time, dut.req_m1, dut.gnt_m1, dut.req_m2, dut.gnt_m2, dut.psel_s, dut.penable_s, dut.pwrite_s, dut.paddr_s, dut.pwdata_s, dut.pready_s, dut.prdata_s);
    end

    initial begin
        $dumpfile("apb_bridge.vcd");
        $dumpvars(0, apb_bridge_tb);
    end

endmodule
