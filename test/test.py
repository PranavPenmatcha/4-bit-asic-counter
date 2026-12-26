import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge


@cocotb.test()
async def test_counter(dut):

    # Initialize inputs
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    dut.rst_n.value = 0

    # Generate a 50 MHz clock
    clock = Clock(dut.clk, 20, unit="ns")
    cocotb.start_soon(clock.start())

    # Hold reset for two clock cycles
    for _ in range(2):
        await FallingEdge(dut.clk)

    assert int(dut.uo_out.value) == 0

    # Release reset
    dut.rst_n.value = 1

    # Test all 16 increments
    for i in range(1, 17):

        await FallingEdge(dut.clk)

        expected = i % 16
        actual = int(dut.uo_out.value)

        assert actual == expected, f"Expected {expected}, got {actual}"
