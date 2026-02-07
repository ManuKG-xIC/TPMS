module apb_slave (
    input wire pclk,
    input wire prstn,
    input wire [31:0] paddr,
    input wire [31:0] pwdata,
    output reg [31:0] prdata,
    input wire pwrite,
    input wire psel,
    input wire penable,
    output reg pready,
    input wire [31:0] base_addr, // Base address for decoding
    input wire [31:0] size // Size of the slave's address space
);

    reg [31:0] data_reg [0:15]; // Example: 16 registers

    always @(psel,penable,pwrite,posedge pclk or negedge prstn) begin
        if (!prstn) begin
            pready <= 1'b0;
            data_reg[paddr[5:2]] <= 32'h00000000;
        end else begin
            if (psel && !penable && !pwrite ) begin
                pready <= 1'b0;
                prdata <= 32'hxxxxxxxx;
            end else if (psel && penable && !pwrite) begin
                    // Read operation        
                    pready <= 1'b1;
                    prdata <= data_reg[paddr[5:2]];
            end else if (psel && !penable && pwrite)begin
                pready <= 1'b0;
                //data_reg[paddr[5:2]] = 32'h00000000;
                //prdata = 32'h00000000;        
            end else if (psel && penable && pwrite)  begin
                    // Write operation
                    pready <= 1'b0;
                    data_reg[paddr[5:2]] <= pwdata; // Access based on address bits
            end else begin
                pready <= 1'b0;
            end
        end
    end

endmodule
