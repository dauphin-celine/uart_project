module tx#(
    parameter int CLK_FREQ = 50_000_000,
    parameter int BAUD_RATE = 115_200
) (
    input logic       clk,
    input logic       rst,
    input logic [7:0] data_in,
    input logic       tx_start,// команда начала передачи; переход из IDLE в START
    output logic      tx, // передаваемый бит
    output logic      tx_busy
);

    localparam int CLK_RATE = CLK_FREQ / BAUD_RATE;

    typedef enum logic [1:0] {START, DATA, STOP, IDLE} statetype;
    statetype state, nextstate;

    logic [2:0] bit_counter;
    logic [$clog2(CLK_RATE)-1:0] baud_counter;
    logic [7:0] tx_data_reg;// промежуточное хранилище байта

    // регистр текущего-следующего состояния
    always_ff @(posedge clk, posedge rst) begin
        if (rst) state <= IDLE;
        else state <= nextstate;
    end

    //регистр перехода КА
    always_comb begin
        // значение по умолчанию; если нет условий перехода, остается старое значение
        nextstate = state;

        case (state) 
            IDLE: begin
                if (tx_start)
                    nextstate = START;
            end
            START: begin
                if (baud_counter == CLK_RATE - 1)
                    nextstate = DATA;
            end
            DATA: begin
                if (baud_counter == CLK_RATE - 1 && bit_counter == 7)
                    nextstate = STOP;
            end
            STOP: begin
                if (baud_counter == CLK_RATE - 1)
                    nextstate = IDLE;
            end
            default: nextstate = IDLE;
        endcase
    end

    // обновление счетчика бода
    always_ff @(posedge clk, posedge rst) begin
        if (rst) 
            baud_counter <= '0;
        else begin
            if (state == IDLE)
                baud_counter <= '0;
            else if (baud_counter == CLK_RATE - 1)
                baud_counter <= '0;
            else 
                baud_counter <= baud_counter + 1;
        end
    end

    // обновление счетчика информационных битов 0 - 7
    always_ff @(posedge clk, posedge rst) begin
        if (rst)
            bit_counter <= '0;
        else begin
            if (state == IDLE)
                bit_counter <= '0;
            else if (state == START)
                bit_counter <= '0;
            else if (state == STOP)
                bit_counter <= '0;
            else if (state == DATA && baud_counter == CLK_RATE - 1) begin
                if (bit_counter == 7)
                    bit_counter <= '0;
                else
                    bit_counter <= bit_counter + 1;
        end
    end
    end

    // сохранение принимаемого бита в промежуточную переменную на случай прекращения передачи
    always_ff @(posedge clk or posedge rst) begin
        if (rst)
            tx_data_reg <= '0;
        else begin
            if (state == IDLE && tx_start)
                tx_data_reg <= data_in;
        end
    end

    always_comb begin
        tx = 1'b1;
        tx_busy = 1'b0;

        case (state)
            IDLE: begin
            end
            START: begin
                tx = 1'b0;
                tx_busy = 1'b1;
            end
            DATA: begin
                tx = tx_data_reg[bit_counter];
                tx_busy = 1'b1;
            end
            STOP: begin
                    tx_busy = 1'b1;
            end
            default: begin
            end
        endcase
    end
endmodule