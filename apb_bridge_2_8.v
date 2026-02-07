module apb_bridge_2_8 (
    input wire pclk,
    input wire prstn
);
    // Address width 
    localparam ADDR_WIDTH = 32;
    localparam DATA_WIDTH = 32;

    // Master 1 signals
    wire [ADDR_WIDTH-1:0] paddr_m1; reg [ADDR_WIDTH-1:0]  prdata_m1;
    wire [DATA_WIDTH-1:0] pwdata_m1;
    wire pwrite_m1, psel_m1, penable_m1, req_m1, gnt_m1; reg  pready_m1;

    // Master 2 signals
    wire [ADDR_WIDTH-1:0] paddr_m2; reg [ADDR_WIDTH-1:0]  prdata_m2;
    wire [DATA_WIDTH-1:0] pwdata_m2;
    wire pwrite_m2, psel_m2, penable_m2, req_m2, gnt_m2; reg  pready_m2;

    // Shared APB bus signals (driven by granted master)
    reg [ADDR_WIDTH-1:0] paddr_s;
    reg [DATA_WIDTH-1:0] pwdata_s;
    reg pwrite_s, psel_s, penable_s;
    wire [DATA_WIDTH-1:0] prdata_s;
    wire pready_s;

    // Slave signals
    wire [DATA_WIDTH-1:0] prdata_s0, prdata_s1, prdata_s2, prdata_s3, prdata_s4, prdata_s5, prdata_s6, prdata_s7;
    wire pready_s0, pready_s1, pready_s2, pready_s3, pready_s4, pready_s5, pready_s6, pready_s7;
    reg psel_s0, psel_s1, psel_s2, psel_s3, psel_s4, psel_s5, psel_s6, psel_s7;

    // Master instances
    apb_master master1 (.pclk(pclk), .prstn(prstn), .paddr(paddr_m1), .pwdata(pwdata_m1), 
                        .prdata(prdata_m1), .pwrite(pwrite_m1), .psel(psel_m1), 
                        .penable(penable_m1), .pready(pready_m1), .req(req_m1), .gnt(gnt_m1));

    apb_master master2 (.pclk(pclk), .prstn(prstn), .paddr(paddr_m2), .pwdata(pwdata_m2), 
                        .prdata(prdata_m2), .pwrite(pwrite_m2), .psel(psel_m2), 
                        .penable(penable_m2), .pready(pready_m2), .req(req_m2), .gnt(gnt_m2));

    // Arbiter (simple round-robin for 2 masters)
    reg current_master; // 0 for M1, 1 for M2

    always @(posedge pclk or negedge prstn) begin
        if (!prstn) begin
            current_master <= 1'b0; // M1 gets priority on reset
        end else begin
            if (req_m1 && req_m2) begin
                // Simple round robin on simultaneous request
                current_master <= ~current_master;
            end else if (req_m1 && !req_m2) begin
                current_master <= 1'b0;
            end else if (!req_m1 && req_m2) begin
                current_master <= 1'b1;
            end
        end
    end

    assign gnt_m1 = req_m1 && (current_master == 1'b0);
    assign gnt_m2 = req_m2 && (current_master == 1'b1);

    // Bridge logic to switch master signals to the shared APB bus when granted
    always @(posedge pclk or negedge prstn) begin
        if (gnt_m1) begin
            paddr_s <= paddr_m1;
            pwdata_s <= pwdata_m1;
            pwrite_s <= pwrite_m1;
            psel_s <= psel_m1;
            penable_s <= penable_m1;
        end else if (gnt_m2) begin
            paddr_s <= paddr_m2;
            pwdata_s <= pwdata_m2;
            pwrite_s <= pwrite_m2;
            psel_s <= psel_m2;
            penable_s <= penable_m2;
        end else begin
            paddr_s <= 32'b0;
            pwdata_s <= 32'b0;
            pwrite_s <= 1'b0;
            psel_s <= 1'b0;
            penable_s <= 1'b0;
        end
    end

    // Decoder for 8 slaves (address ranges must be defined)
    // Assuming 32-bit address space, each slave gets a 4MB range (top 5 bits for decoding)
    // S0: 0x0000_0000 - 0x003F_FFFF
    // S1: 0x0040_0000 - 0x007F_FFFF
    // ...
    // S7: 0x01C0_0000 - 0x01FF_FFFF
    
    always @(*) begin
        psel_s0 = psel_s && (paddr_s[31:22] == 10'b0000000000); // Example simple decode
        psel_s1 = psel_s && (paddr_s[31:22] == 10'b0000000001);
        psel_s2 = psel_s && (paddr_s[31:22] == 10'b0000000010);
        psel_s3 = psel_s && (paddr_s[31:22] == 10'b0000000011);
        psel_s4 = psel_s && (paddr_s[31:22] == 10'b0000000100);
        psel_s5 = psel_s && (paddr_s[31:22] == 10'b0000000101);
        psel_s6 = psel_s && (paddr_s[31:22] == 10'b0000000110);
        psel_s7 = psel_s && (paddr_s[31:22] == 10'b0000000111);
    end

    // Slave instances
    apb_slave slave0 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s0), .pwrite(pwrite_s), .psel(psel_s0), .penable(penable_s), .pready(pready_s0), .base_addr(32'h0000_0000), .size(32'h0040_0000));
    apb_slave slave1 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s1), .pwrite(pwrite_s), .psel(psel_s1), .penable(penable_s), .pready(pready_s1), .base_addr(32'h0040_0000), .size(32'h0040_0000));
    apb_slave slave2 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s2), .pwrite(pwrite_s), .psel(psel_s2), .penable(penable_s), .pready(pready_s2), .base_addr(32'h0080_0000), .size(32'h0040_0000));
    apb_slave slave3 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s3), .pwrite(pwrite_s), .psel(psel_s3), .penable(penable_s), .pready(pready_s3), .base_addr(32'h00C0_0000), .size(32'h0040_0000));
    apb_slave slave4 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s4), .pwrite(pwrite_s), .psel(psel_s4), .penable(penable_s), .pready(pready_s4), .base_addr(32'h0100_0000), .size(32'h0040_0000));
    apb_slave slave5 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s5), .pwrite(pwrite_s), .psel(psel_s5), .penable(penable_s), .pready(pready_s5), .base_addr(32'h0140_0000), .size(32'h0040_0000));
    apb_slave slave6 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s6), .pwrite(pwrite_s), .psel(psel_s6), .penable(penable_s), .pready(pready_s6), .base_addr(32'h0180_0000), .size(32'h0040_0000));
    apb_slave slave7 (.pclk(pclk), .prstn(prstn), .paddr(paddr_s), .pwdata(pwdata_s), .prdata(prdata_s7), .pwrite(pwrite_s), .psel(psel_s7), .penable(penable_s), .pready(pready_s7), .base_addr(32'h01C0_0000), .size(32'h0040_0000));

    // Multiplex slave responses back to the correct master
    always @(*) begin
        // PREADY multiplexer
        if (gnt_m1) begin
            if (psel_s0) pready_m1 = pready_s0;
            else if (psel_s1) pready_m1 = pready_s1;
            else if (psel_s2) pready_m1 = pready_s2;
            else if (psel_s3) pready_m1 = pready_s3;
            else if (psel_s4) pready_m1 = pready_s4;
            else if (psel_s5) pready_m1 = pready_s5;
            else if (psel_s6) pready_m1 = pready_s6;
            else if (psel_s7) pready_m1 = pready_s7;
            else pready_m1 = 1'b0; // Default if no slave selected (error case or decode issue)
        end else pready_m1 = 1'b0;

        if (gnt_m2) begin
            if (psel_s0) pready_m2 = pready_s0;
            else if (psel_s1) pready_m2 = pready_s1;
            else if (psel_s2) pready_m2 = pready_s2;
            else if (psel_s3) pready_m2 = pready_s3;
            else if (psel_s4) pready_m2 = pready_s4;
            else if (psel_s5) pready_m2 = pready_s5;
            else if (psel_s6) pready_m2 = pready_s6;
            else if (psel_s7) pready_m2 = pready_s7;
            else pready_m2 = 1'b0;
        end else pready_m2 = 1'b0;

        // PRDATA multiplexer (for read operations)
        if (psel_s0 & penable_s) prdata_m1 = prdata_s0; // Simplification: assuming only one master granted at a time
        else if (psel_s1 && penable_s) prdata_m1 = prdata_s1;
        else if (psel_s2 && penable_s) prdata_m1 = prdata_s2;
        else if (psel_s3 && penable_s) prdata_m1 = prdata_s3;
        else if (psel_s4 && penable_s) prdata_m1 = prdata_s4;
        else if (psel_s5 && penable_s) prdata_m1 = prdata_s5;
        else if (psel_s6 && penable_s) prdata_m1 = prdata_s6;
        else if (psel_s7 && penable_s) prdata_m1 = prdata_s7;
        else prdata_m1 = 32'b0; // Default read data

        if (psel_s0 & penable_s) prdata_m2 = prdata_s0;
        else if (psel_s1 && penable_s) prdata_m2 = prdata_s1;
        else if (psel_s2 && penable_s) prdata_m2 = prdata_s2;
        else if (psel_s3 && penable_s) prdata_m2 = prdata_s3;
        else if (psel_s4 && penable_s) prdata_m2 = prdata_s4;
        else if (psel_s5 && penable_s) prdata_m2 = prdata_s5;
        else if (psel_s6 && penable_s) prdata_m2 = prdata_s6;
        else if (psel_s7 && penable_s) prdata_m2 = prdata_s7;
        else prdata_m2 = 32'b0;
    end

endmodule
