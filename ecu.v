`timescale 1ns/1ps

module ecu_full_can #(
    parameter ID_WIDTH   = 11,   // Number of ID bits
    parameter DATA_WIDTH = 8,    // Number of data bits
    parameter CRC_WIDTH  = 4     // Number of CRC bits
)(
    input  wire                   clk,
    input  wire                   rst,
    input  wire                   send_req,
    input  wire [ID_WIDTH-1:0]    id_in,
    input  wire [DATA_WIDTH-1:0]  data_in,
    input  wire                   bus_in,
    output reg                    bus_out,
    output reg [ID_WIDTH-1:0]     id_out,
    output reg [DATA_WIDTH-1:0]   data_out,
    output reg [CRC_WIDTH-1:0]    crc_out,
    output reg                    error_flag
);

    // Calculate total frame width including SOF
    localparam FRAME_WIDTH = 1 + ID_WIDTH + DATA_WIDTH + CRC_WIDTH; // SOF + ID + Data + CRC

    // Registers
    reg [FRAME_WIDTH-1:0] frame_tx;
    reg [FRAME_WIDTH-1:0] frame_rx;
    reg [CRC_WIDTH-1:0]   crc_gen;
    reg [$clog2(FRAME_WIDTH)-1:0] bit_ptr;
    reg [2:0]              stuff_count;
    reg                    last_bit;
    reg                    is_tx;   // distinguish TX vs RX for ACK

    // State machine
    typedef enum logic [2:0] {IDLE, TX, STUFF, RX, ACK, INTERFRAME} state_t;
    state_t state;

    // Simple CRC: XOR halves of data
    always @(*) begin
        crc_gen = data_in[DATA_WIDTH/2-1:0] ^ data_in[DATA_WIDTH-1:DATA_WIDTH/2];
    end

    // Build transmit frame: {SOF + ID + Data + CRC}
    always @(*) begin
        frame_tx = {1'b0, id_in, data_in, crc_gen};
    end

    // Main state machine
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state       <= IDLE;
            bus_out     <= 1'b1; // recessive idle
            bit_ptr     <= 0;
            stuff_count <= 0;
            last_bit    <= 1'b1;
            id_out      <= 0;
            data_out    <= 0;
            crc_out     <= 0;
            error_flag  <= 0;
            is_tx       <= 0;
        end else begin
            case(state)
                IDLE: begin
                    bus_out     <= 1'b1;
                    bit_ptr     <= 0;
                    stuff_count <= 0;
                    last_bit    <= 1'b1;
                    is_tx       <= 0;
                    if(send_req) begin
                        state <= TX;
                        is_tx <= 1;
                    end
                end

                TX: begin
                    bus_out <= frame_tx[bit_ptr];

                    // Arbitration check
                    if(frame_tx[bit_ptr] == 1'b1 && bus_in == 1'b0) begin
                        // Lost arbitration → switch to RX
                        state   <= RX;
                        bus_out <= 1'b1;
                        is_tx   <= 0;
                    end else begin
                        // Bit-stuffing
                        if(frame_tx[bit_ptr] == last_bit) begin
                            stuff_count <= stuff_count + 1;
                            if(stuff_count == 5) begin
                                state <= STUFF;
                                stuff_count <= 0;
                            end
                        end else begin
                            stuff_count <= 1;
                        end
                        last_bit <= frame_tx[bit_ptr];

                        // Move to next bit
                        if(bit_ptr < FRAME_WIDTH-1)
                            bit_ptr <= bit_ptr + 1;
                        else
                            state <= ACK;
                    end
                end

                STUFF: begin
                    // Insert opposite bit
                    bus_out  <= ~last_bit;
                    last_bit <= ~last_bit;
                    state    <= TX;
                end

                RX: begin
                    frame_rx[bit_ptr] <= bus_in;

                    // Stuff error detection (only flag if 6 in a row)
                    if(bus_in == last_bit) begin
                        stuff_count <= stuff_count + 1;
                        if(stuff_count == 6) error_flag <= 1;
                    end else begin
                        stuff_count <= 1;
                    end
                    last_bit <= bus_in;

                    if(bit_ptr < FRAME_WIDTH-1)
                        bit_ptr <= bit_ptr + 1;
                    else begin
                        bit_ptr  <= 0;
                        id_out   <= frame_rx[FRAME_WIDTH-2 -: ID_WIDTH];
                        data_out <= frame_rx[FRAME_WIDTH-2-ID_WIDTH -: DATA_WIDTH];
                        crc_out  <= frame_rx[CRC_WIDTH-1:0];
                        state    <= ACK;
                    end
                end

                ACK: begin
                    if(!is_tx) begin
                        bus_out <= 1'b0; // Receiver drives ACK (dominant)
                    end else begin
                        bus_out <= 1'b1; // Transmitter releases line
                    end
                    state <= INTERFRAME;
                end

                INTERFRAME: begin
                    bus_out <= 1'b1; // idle between frames
                    state   <= IDLE;
                end

            endcase
        end
    end

endmodule
