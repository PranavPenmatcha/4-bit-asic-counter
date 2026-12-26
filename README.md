# 4-Bit Synchronous Counter ASIC

A four-bit binary counter designed from Boolean logic in Verilog, verified through simulation, and hardened using Tiny Tapeout's IHP SG13CMOS5L (130 nm) flow. It counts from 0 to 15 on rising clock edges, wraps to 0, and has a synchronous active-low reset.

## 1. Initial circuit

I started by considering a ripple counter, then switched to a synchronous architecture: four D flip-flops share the same clock, and combinational feedback calculates the next count.

![Initial synchronous counter circuit](docs/images/initial-circuit.svg)

## 2. Boolean logic

Each bit toggles when all lower-order bits are high:

$$
\begin{aligned}
D_0 &= \overline{Q_0}\\
D_1 &= Q_1 \oplus Q_0\\
D_2 &= Q_2 \oplus (Q_0Q_1)\\
D_3 &= Q_3 \oplus (Q_0Q_1Q_2)
\end{aligned}
$$

When `rst_n = 0`, the next state is `0000` regardless of the current count.

## 3. Verilog implementation

`counter.v`:

```verilog
module counter (
    input wire clk,
    input wire rst_n,
    output reg [3:0] q
);
    wire [3:0] d;

    assign d[0] = ~q[0];
    assign d[1] = q[1] ^ q[0];
    assign d[2] = q[2] ^ (q[0] & q[1]);
    assign d[3] = q[3] ^ (q[0] & q[1] & q[2]);

    always @(posedge clk) begin
        if (!rst_n)
            q <= 4'b0000;
        else
            q <= d;
    end
endmodule
```

## 4. Design and verification flow

The following commands reproduce the workflow, starting in `~/ASIC/Learning/Counter` on an Apple Silicon M2 MacBook Air.

### 1. Write the RTL — `counter.v`

Used Neovim to implement the four next-state equations, four rising-edge flip-flops, and synchronous reset shown above.

### 2. Simulate the RTL — Verilog testbench

Created `counter_tb.v` with a 10 ns clock period (`always #5 clk = ~clk`), held reset low for 20 ns, then simulated the counter for 160 ns. Used Icarus Verilog and Surfer to inspect the VCD waveform.

```sh
iverilog -Wall -o counter_sim counter.v counter_tb.v
vvp counter_sim
surfer counter.vcd
```

**Result:** All 16 states appeared in order, including `1111 → 0000`.

### 3. Synthesize the logic — Yosys

```sh
yosys -p 'read_verilog counter.v; synth -top counter; stat; write_verilog counter_synth.v; show -format svg -prefix counter_schematic'
```

**Result:** 10 generic logic cells: 4 synchronous-reset DFFs, 2 XORs, 1 XNOR, 1 AND, 1 NAND, and 1 NOT. [View the synthesized schematic](docs/images/yosys-schematic.svg).

### 4. Integrate with Tiny Tapeout

Created `4-bit-asic-counter` using the Tiny Tapeout IHP Verilog template and moved the counter into `src/counter.v`.

- `src/project.v`: instantiated the counter and connected its four outputs to `uo_out[3:0]`; tied unused outputs low.
- `info.yaml`: configured the top module, source files, 50 MHz target clock and 1 × 1 tile.
- `test/Makefile`: included both Verilog source files.
- `test/tb.v`: instantiated the Tiny Tapeout top module.

Checked the wrapper for compilation errors:

```sh
iverilog -Wall -s tt_um_pranavpenmatcha_counter \
    -o /tmp/counter_check src/project.v src/counter.v
```

### 5. Automated verification — `test/test.py`

Wrote a cocotb test with a 20 ns clock period (50 MHz). Held reset for two falling edges, released reset, then checked all 16 increments using `expected = i % 16`.

```sh
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r test/requirements.txt
cd test
make
python -m cocotb_tools.check_results results.xml
cd ..
```

**Result:** `TESTS=1 PASS=1 FAIL=0` at 350 ns.

### 6. Generate the physical layout — GitHub Actions

Committed the RTL, configuration and tests, then pushed to GitHub.

```sh
git add src/ info.yaml test/
git commit -m "Implement and verify 4-bit synchronous counter"
git push origin HEAD
```

Tiny Tapeout ran technology mapping, placement, clock-tree synthesis and routing to generate the GDSII layout. After rerunning the GDS workflow, all four jobs passed: GDS generation, precheck, gate-level test and viewer.

### 7. Inspect the layout

Opened the generated layout in the [Tiny Tapeout GDS Viewer](https://gds-viewer.tinytapeout.com/), hid the filler and decoupling cells, and inspected the mapped standard cells.

## 5. Final mapped circuit

The highlighted area contains the main functional logic. Most of the tile is occupied by repeated physical support cells.

![Actual GDS layout with functional logic highlighted](docs/images/layout-annotated.png)

![Actual GDS viewer close-up of the functional region](docs/images/layout-closeup.png)

Key standard cells identified in the viewer (excluding the `sg13cmos5l_` prefix):

| Standard cell | Count | Function |
|---|---:|---|
| **`dfrbpq_1`** | **4** | D flip-flops with reset capability |
| `and2_1` | 3 | Two-input AND |
| `nand2_1` | 1 | Two-input NAND |
| `nand3_1` | 1 | Three-input NAND |
| `nor2b_1` | 1 | NOR with one inverted input |
| `xor2_1` | 1 | XOR |
| `xnor2_1` | 2 | XNOR |

The cell inventory is consistent with the following equivalent circuit. The reset AND gates force the D inputs to zero when `rst_n = 0`, so the reset takes effect on the next rising edge. The first inverter and reset AND can combine into a NOR2B cell.

![Equivalent final mapped counter circuit](docs/images/mapped-circuit.svg)

*The circuit is inferred from the cell inventory and RTL; exact cell-to-cell connections, reset pin usage, and inserted buffers/delay cells require checking the mapped netlist.*

## 6. Physical design results

| Metric | Result |
|---|---|
| Process | IHP SG13CMOS5L (130 nm) |
| Tile allocation | 1 × 1 |
| Target clock | 50 MHz |
| Flip-flops | 4 |
| Logic utilization | 1.688% |
| Routed wire length | 628 µm |
| RTL and gate-level tests | Passed |
| GDS generation and precheck | Passed |
| Layout viewer | Passed |

The GDSII layout has been generated and inspected; silicon has not yet been fabricated. The successful GDS run reported two linter warnings.

Built with the [Tiny Tapeout IHP Verilog template](https://github.com/TinyTapeout/ttihp-verilog-template), under its included Apache-2.0 license.
