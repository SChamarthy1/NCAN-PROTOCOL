`timescale 1ns/1ps

module ecu_full_can_tb;

    // Parameters
    parameter ID_WIDTH   = 11;
    parameter DATA_WIDTH = 8;
    parameter CRC_WIDTH  = 4;

    // Clock and Reset
    reg clk, rst;

    // Shared CAN Bus (wired-AND behavior)
    wire bus_wire;
    wire bus_a_out, bus_b_out;

    // Node A (Transmitter) Signals
    reg send_req_a;
    reg [ID_WIDTH-1:0]   id_a;
    reg [DATA_WIDTH-1:0] data_a;

    // Node B (Receiver) Outputs
    wire [ID_WIDTH-1:0]  id_b;
    wire [DATA_WIDTH-1:0] data_b;
    wire [CRC_WIDTH-1:0] crc_b;
    wire error_b;

    // Combine outputs (dominant = 0, recessive = 1)
    assign bus_wire = bus_a_out & bus_b_out;

    // === Instantiate Node A (Transmitter) ===
    ecu_full_can #(
        .ID_WIDTH(ID_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .CRC_WIDTH(CRC_WIDTH)
    ) node_a (
        .clk(clk),
        .rst(rst),
        .send_req(send_req_a),
        .id_in(id_a),
        .data_in(data_a),
        .bus_in(bus_wire),
        .bus_out(bus_a_out),
        .id_out(),
        .data_out(),
        .crc_out(),
        .error_flag()
    );

    // === Instantiate Node B (Receiver) ===
    ecu_full_can #(
        .ID_WIDTH(ID_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .CRC_WIDTH(CRC_WIDTH)
    ) node_b (
        .clk(clk),
        .rst(rst),
        .send_req(1'b0),
        .id_in(11'd0),
        .data_in(8'd0),
        .bus_in(bus_wire),
        .bus_out(bus_b_out),
        .id_out(id_b),
        .data_out(data_b),
        .crc_out(crc_b),
        .error_flag(error_b)
    );

    // === Clock Generation ===
    initial begin
        clk = 0;
        forever #5 clk = ~clk; // 100 MHz clock
    end

    // === Stimulus ===
    initial begin
        $dumpfile("ecu_full_can_tb.vcd");
        $dumpvars(0, ecu_full_can_tb);

        // Initialize
        rst = 1;
        send_req_a = 0;
        id_a = 11'h15A;
        data_a = 8'hA5;

        #20;
        rst = 0;
        #20;

        // Trigger Node A transmission
        send_req_a = 1;
        #10;
        send_req_a = 0;

        // Wait for communication to complete
        #1000;

        // Display results
        $display("=== Received Frame at Node B ===");
        $display("ID   : %h", id_b);
        $display("DATA : %h", data_b);
        $display("CRC  : %h", crc_b);
        $display("ERROR FLAG : %b", error_b);

        $finish;
    end

endmodule
