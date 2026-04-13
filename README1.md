Full CAN Protocol Controller in Verilog

Project Overview

This project implements a **Full CAN (Controller Area Network) protocol controller** using **Verilog HDL** and verifies its functionality using a self-checking testbench.

The design simulates communication between two Electronic Control Units (ECUs) connected through a **shared CAN bus**, demonstrating how reliable and collision-free communication happens in automotive and embedded systems.

Features Implemented :

This mini CAN controller supports core CAN protocol mechanisms:

->CAN frame transmission and reception
->Bus arbitration (collision avoidance)
->Bit stuffing and de-stuffing
->CRC generation
->Acknowledgment (ACK) mechanism
->Error detection
->Wired-AND CAN bus behaviour

About CAN Protocol :

Controller Area Network (CAN) is a multi-master, message-based communication protocol widely used in:

* Automotive ECUs
* Industrial automation
* Robotics
* Embedded distributed systems

Multiple nodes share a single bus and communicate without collisions using bitwise arbitration.

---

System Architecture

 Nodes in the Network :

The simulation contains two CAN nodes:

| Node   | Role            |
| ------ | --------------- |
| Node A | Transmitter ECU |
| Node B | Receiver ECU    |

Both nodes use the same module:

ecu_full_can.v

CAN Bus Implementation

The CAN bus follows dominant/recessive logic:

| Bit | Meaning   |
| --- | --------- |
| 0   | Dominant  |
| 1   | Recessive |

Bus is modeled using wired-AND logic:

verilog

assign bus_wire = bus_a_out & bus_b_out;


If any node sends `0`, the bus becomes `0` → enabling arbitration.

---

CAN Frame Format Used

The transmitted frame consists of:

| Field                | Width   |
| -------------------- | ------- |
| SOF (Start of Frame) | 1 bit   |
| Identifier           | 11 bits |
| Data                 | 8 bits  |
| CRC                  | 4 bits  |

Total frame size = 24 bits

Frame construction:

verilog
frame_tx = {SOF, ID, DATA, CRC};

Key Functional Blocks

CRC Generation

A simple XOR-based CRC is used:

verilog
crc = first_half_data ^ second_half_data;

Ensures data integrity during reception.

---

Bus Arbitration

If a node transmits recessive (1) but reads dominant (0),
it **loses arbitration** and switches to receiver mode.

```verilog
if(tx_bit == 1 && bus_in == 0)
    Lost arbitration → switch to RX
```

This guarantees **collision-free communication**.

---

### 🔹 Bit Stuffing

To maintain synchronization, an opposite bit is inserted after 5 identical bits.

Receiver detects stuffing errors if 6 identical bits occur.

---

ACK Mechanism

After successful reception:

* Receiver sends dominant bit (ACK)
* Transmitter releases the bus

---
Error Detection

The design detects:

* Bit stuffing errors
* Bus conflicts

Error is indicated using:

```
error_flag
```

---

Testbench

Testbench file:

```
ecu_full_can_tb.v
```

Test Flow

1. Reset system
2. Load ID and Data
3. Trigger transmission from Node A
4. Node B receives frame
5. Display received results

Example test values:

```
ID   = 0x15A
DATA = 0xA5
```

Simulation output prints:

```
Received ID
Received DATA
CRC
Error Flag
```

---

Tools Used

* Verilog HDL
* Icarus Verilog / ModelSim / Vivado Simulator
* GTKWave (for waveform viewing)

---

Project Structure

```
--->ecu_full_can.v        # CAN controller module
--->ecu_full_can_tb.v     # Testbench
--->README.md


How to Run Simulation (Icarus Verilog)

Compile:

```bash
iverilog -o can_sim ecu_full_can.v ecu_full_can_tb.v
```

Run:

```bash
vvp can_sim
```

View waveform:

```bash
gtkwave ecu_full_can_tb.vcd

Conclusion

This project demonstrates a hardware-level implementation of the CAN protocol with key real-world features such as arbitration, CRC, bit stuffing, and ACK handling.

It serves as a learning model for automotive and embedded communication systems.


