module rx#(
    parameter CLK_FREQ = 50_000_000,
    parameter BAUD_RATE = 115_200
) (
    input logic clk,
    input logic rst,
    input logic rx, // детектор получаемого бита

    output logic [7:0] data_out, // итоговый пакет
    output logic rx_valid // сигнал успешно полученного байта
);

    localparam int CLK_RATE = CLK_FREQ / BAUD_RATE;
    localparam int CLK_RATE_HALF = CLK_RATE / 2;

    typedef enum logic [1:0] {START, DATA, STOP, IDLE} statetype;
    statetype state, nextstate;

    logic [2:0] bit_counter;
    logic [$clog2(CLK_RATE)-1:0] baud_counter;
    logic [7:0] rx_data_reg;

    // нужна синхронизация входного сигнала для исключения метастабильности с учетом TX
    // два последовательных буфера: вход rx -> meta -> итоговый синхронизированный sync
    logic rx_meta;
    logic rx_sync;

    always_ff @(posedge clk, posedge rst) begin
        if (rst) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    always_ff @(posedge clk, posedge rst) begin
        if (rst) 
            state <= IDLE;
        else state <= nextstate;
    end

    always_comb begin
        nextstate = state;

        case(state)
            IDLE: begin
                if (~rx_sync)
                    nextstate = START;
            end
            START: begin
                if (baud_counter == CLK_RATE_HALF - 1)
                    if (~rx_sync)
                        nextstate = DATA;
                    else 
                        nextstate = IDLE;
            end
            DATA: begin
                if ((baud_counter == CLK_RATE - 1) && bit_counter == 7)
                    nextstate = STOP;
            end
            STOP: begin
                if (baud_counter == CLK_RATE - 1) begin
                    if (rx_sync)
                        nextstate = IDLE; end
            end
            default: nextstate = IDLE;
        endcase
    end

    always_ff @(posedge clk, posedge rst) begin
        if (rst)
            rx_valid <= 1'b0;
        else begin
            rx_valid <= 1'b0;
            if (state == STOP)
                if (baud_counter == CLK_RATE - 1)
                    if (rx_sync)
                        rx_valid <= 1'b1;
        end
    end

    always_ff @(posedge clk, posedge rst) begin
        if (rst)
            baud_counter <= '0;
        else begin
            if (state == IDLE)
                baud_counter <= '0;
            else if (state == START) begin
                if (baud_counter == CLK_RATE_HALF - 1)
                    baud_counter <= '0;
                else
                    baud_counter <= baud_counter + 1;
            end else if (state == DATA) begin
                if (baud_counter == CLK_RATE -1)
                    baud_counter <= '0;
                else
                    baud_counter <= baud_counter + 1;
            end else if (state == STOP) begin
                if (baud_counter == CLK_RATE -1)
                    baud_counter <= '0;
                else
                    baud_counter <= baud_counter + 1;
            end
        end
    end

