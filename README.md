# AXI-Lite 8-bit LFSR (Linear Feedback Shift Register)

![Block Diagram](img/blk_dgm.png)

## 📌 Overview
This repository contains an 8-bit **Linear Feedback Shift Register (LFSR)** IP core with an **AXI-Lite slave interface**. It allows a host processor to dynamically configure the LFSR's seed, tap polynomial, and execution state via memory-mapped registers. 

The project includes the synthesizeable RTL, a Verilog testbench for simulation, and a Python-based terminal visualizer to analyze the generated pseudo-random bit sequence.

## ✨ Features
*   **AXI-Lite Integration**: Memory-mapped control and status registers.
*   **Programmable LFSR Engine**:
    *   **Dynamic Seed**: Set the starting 8-bit value.
    *   **Dynamic Taps (Polynomial)**: Configure the feedback taps for different maximal or varying sequence lengths.
    *   **Start/Stop Control**: Granular start, stop, and enable flow control via the AXI interface.
*   **Terminal-based Visualizer**: A stunning Python script powered by `rich` to analyze uniformity, calculate the period, graph distributions, and display simulation output.

---

## 📂 Directory Structure

```text
LFSR_AXI/
├── img/                        # Relevant simulation and visualizer outputs
├── rtl/                        # RTL Source Files
│   ├── top_module.v            # Top-level wrapper (Connects AXI + LFSR)
│   ├── axil_regs.v             # AXI-Lite Slave interface & register bank
│   └── lfsr_core.v             # Parameterizable 8-bit LFSR shifting logic
│
└── tb/                         # Testbench & Verification Hub
    ├── lfsr_tb.v               # Simulates AXI writes and exports `lfsr_output.hex`
    └── display_lfsr.py         # Terminal UI script to analyze LFSR pseudo-randomness
```

---

## 🧠 Hardware Architecture

The design is split into two primary components connected within the `top_module.v`:
1.  **AXI-Lite Slave (`axil_regs.v`)**: Decodes standard AXI-Lite transactions, handling `aw`, `w`, `b`, `ar`, and `r` channels. Maps processor reads and writes to physical flip-flops.
2.  **LFSR Core (`lfsr_core.v`)**: Consists of an 8-bit register that shifts on every clock cycle (when enabled) and feeds back bits XORed with the polynomial taps mask. 

### 🗺️ Register Map (Base Addr + Offset)
| Offset | Register Name | Access | Width | Description |
| :--- | :--- | :--- | :--- | :--- |
| `0x00` | `start_reg` | R/W | 1-bit | Write `1` to load seed and start LFSR shifting. |
| `0x04` | `stop_reg` | R/W | 1-bit | Write `1` to stop the LFSR shifting process. |
| `0x08` | `seed_reg` | R/W | 8-bit | The initial seed value (e.g., `0xA5`). Cannot be 0. |
| `0x0C` | `taps_reg` | R/W | 8-bit | LFSR tap polynomial (e.g., `0xE1` for maximal length). |
| `0x10` | `lfsr_val` | R/O | 8-bit | Returns the current 8-bit pseudo-random value. |

---

## 🧪 Simulation and Visualization

The testbench (`lfsr_tb.v`) stimulates the AXI bus and initiates a sequence generation using a seed of `0xA5` and a maximal-length polynomial tap of `0xE1`. It lets the design run, captures 255 clock cycles (2^8 - 1), and dumps this memory log to `lfsr_output.hex`.

![Simulation Waveform](img/simulation_waveform.png)
*(Vivado Simulation Waveform depicting AXI initialization and shifting)*

### 🐍 Python Visualizer Analyzer
To verify the output realistically, you can process the dumped hex through the included beautiful Python script. 

**Configuration Output:**  
![Configuration](img/config_output_py.png)

**Sequence Visualization:**  
![Sequence Output](img/output_sequence_of_lfsr.png)

**Execution Period and Statistics Verification:**  
![Statistics](img/statistics.png)

**Sequence Distribution (Histogram):**  
![Value Distribution](img/value_distribution.png)

---

## 🚀 How to Run

### 1️⃣ Run the Verilog Simulation
Simulate `lfsr_tb.v` in your preferred tool (Vivado, ModelSim, Iverilog).
The testbench will report:
```text
Done! Wrote 255 values to lfsr_output.hex
```

*(You can verify completion in your console — see `img/vivado_console.png` for reference).*

### 2️⃣ Analyze with the Python Script
Ensure you have Python installed, then install the `rich` UI library. You can optionally do this in a virtual environment:

```bash
cd tb
python -m venv .venv
# On Windows
.venv\Scripts\activate
# On Linux/Mac
# source .venv/bin/activate

pip install rich
python display_lfsr.py lfsr_output.hex
```
Enjoy the rich aesthetic tables verifying your hardware's pseudo-randomness!

A project by:
[Vamshikrishna V Bidari](https://github.com/VamshikrishnaBidari)
[Vikram Singh](https://github.com/Vikram131205)
