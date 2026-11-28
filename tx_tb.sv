`timescale 1ns/1ps

module tb_tx;

logic clk;
logic rst;
logic tx_start;
logic tx;
logic tx_busy;
logic [7:0] data_in;

tx dut (
    .clk(clk),
    .rst(rst),
    .tx_start(tx_start),
    .tx(tx),
    .tx_busy(tx_busy),
    .data_in(data_in)
);

    initial clk = 0;

    always #10 clk = ~clk;

initial begin
    rst = 1;
    tx_start = 0;
    data_in = 8'h41;

    #95;
    rst = 0;

        @(negedge clk);
        tx_start = 1'b1;

        @(negedge clk);
        tx_start = 1'b0;

        wait(tx_busy == 1'b1);

        repeat (217) @(posedge clk);

        if (tx != 1'b0)
            $error("Start bit error");


        for (int i = 0; i < 8; ++i) begin
            repeat (434) @(posedge clk);
            if (tx !== data_in[i])
                $error("Input bit %0d error", i);
        end
                
        repeat (434) @(posedge clk);

        if (tx !== 1'b1)
            $error("Stop bit error");

        wait(tx_busy == 1'b0);

        if (tx !== 1'b1)
            $error("STOP state error");

        $display("UART TX module test finished");
        $finish;
end
endmodule

    

