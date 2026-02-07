module apb_master (
    input wire pclk,
    input wire prstn,
    output reg [31:0] paddr,
    output reg [31:0] pwdata,
    input wire [31:0] prdata,
    output reg pwrite,
    output reg psel,
    output reg penable,
    input wire pready,
    // Arbitration signals (for bridge interface)
    output reg req,
    input wire gnt
);

    parameter S_IDLE = 2'b00;
    parameter S_SETUP = 2'b01;
    parameter S_ACCESS = 2'b10;

    reg [1:0] state, next_state;
    reg [31:0] addr_reg;
    reg [31:0] wdata_reg;
    reg write_reg;
    reg trans_valid ;

    always @(posedge pclk or negedge prstn) begin
        if (!prstn) begin
            state <= S_IDLE;
            req <= 1'b0;
        end else begin
            state <= next_state;
            if (state == S_ACCESS && pready && gnt) begin
                req <= 1'b0; // Deassert request after transfer
            end
        end
    end

    always @(posedge pclk or negedge prstn,state) begin
        //next_state <= state;
        case (state)
            S_IDLE: begin
                psel <= 1'b0;
                penable <= 1'b0;
                if (trans_valid || write_reg) begin
                    req <= 1'b1; // Assert request for bus
                    if (gnt) begin // Only transition if granted
                        next_state <= S_SETUP;
                    end
                end else begin
                    next_state<= S_IDLE;
                end
            end
            S_SETUP: begin
                if ((write_reg || trans_valid ) ==1'b1)  begin
                    psel <= 1'b1;
                    penable <= 1'b0;
                    paddr <= addr_reg;
                    pwdata <= wdata_reg;
                    next_state <= S_ACCESS;
                end else begin
                    next_state <= S_IDLE;
                end
            end
            S_ACCESS: begin
                psel <= 1'b1;
                penable <= 1'b1;
                if (pready) begin
                    penable <= 1'b0; // Transfer complete in one cycle if ready
                    if (trans_valid) begin
                        next_state <= S_SETUP;
                    end else begin
                        req <= 1'b0; // Deassert req for idle
                        next_state <= S_IDLE;
                    end
                end else begin
                    next_state <= S_ACCESS; // Wait state
                    //req <= 1'b1;//Added
                end
            end
            default: next_state <= S_IDLE;
        endcase
    end

    // Drive APB signals when granted
    always @(posedge pclk or negedge prstn) begin
        if (!prstn) begin
            paddr <= 32'b0;
            pwdata <= 32'b0;
            pwrite <= 1'b0;
        end else begin
            if (gnt) begin
                // before it was here
                //paddr = addr_reg;
                //pwdata = wdata_reg;
                pwrite <= write_reg;
            end
        end
    end

    // Task for initiating a transaction from testbench
    task write_trans(input [31:0] addr, input reg [31:0] data);
    
	begin
        @(posedge pclk);
            addr_reg = addr;
            wdata_reg = data;
            write_reg = 1'b1;
            #10;
        @(posedge pclk);   
        trans_valid =1'b1; 
        #60;   
        @(posedge pclk);
        //wait (pready & penable); 
        trans_valid = 1'b0; 
	end
    endtask

    task read_trans(input [31:0] addr, output [31:0] data);
	begin
        @(posedge pclk);
        addr_reg = addr;
        write_reg = 1'b0;
        #10;
        @(posedge pclk)       
        trans_valid = 1'b1;
        #30;
        @(posedge pclk);
        //wait (pready && penable);
        data = prdata;       
        trans_valid = 1'b0; 
	end
    endtask

endmodule
