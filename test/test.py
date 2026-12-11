# SPDX-FileCopyrightText: © 2024 Tiny Tapeout
# SPDX-License-Identifier: Apache-2.0
# Assignment 22, Talha Ali: traffic light controller test in fast mode (ui_in[1] = 1, 1 s = 4 clocks).
# Checks: highway green with no car, the 5 s minimum green, yellow 3 s, farm green 10 s, farm yellow 3 s,
# return to highway green, and the seconds-left output.

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles

GREEN, YELLOW, RED = 0b001, 0b010, 0b100
SEC = 4  # clocks per second in fast mode


def lights(dut):
    v = int(dut.uo_out.value)
    return v & 7, (v >> 3) & 7


def sec_left(dut):
    return int(dut.uio_out.value) & 0xF


async def seconds_in(dut, hw, fm):
    """count how many whole seconds the lights stay at (hw, fm)"""
    n = 0
    while lights(dut) == (hw, fm):
        await ClockCycles(dut.clk, 1)
        n += 1
        assert n < 100 * SEC, "stuck"
    return n / SEC


@cocotb.test()
async def test_traffic(dut):
    dut._log.info("Start")
    clock = Clock(dut.clk, 100, unit="ns")   # 10 MHz
    cocotb.start_soon(clock.start())
    dut.ena.value = 1
    dut.ui_in.value = 0b10      # fast mode, no car
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 5)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 1)
    assert int(dut.uio_oe.value) == 0x0F

    # no car: highway stays green
    assert lights(dut) == (GREEN, RED)
    await ClockCycles(dut.clk, 40 * SEC)
    assert lights(dut) == (GREEN, RED) and sec_left(dut) == 0
    dut._log.info("No car for 40 s: highway green, farm red, sec_left = 0")

    # car arrives after the minimum green is over: yellow starts at once
    dut.ui_in.value = 0b11
    await ClockCycles(dut.clk, 2)
    assert lights(dut) == (YELLOW, RED) and sec_left(dut) == 3
    t = await seconds_in(dut, YELLOW, RED)
    dut._log.info(f"Highway yellow for {t:.2f} s")
    assert 2.5 < t <= 3.5
    assert lights(dut) == (RED, GREEN) and sec_left(dut) == 10
    t = await seconds_in(dut, RED, GREEN)
    dut._log.info(f"Farm green for {t:.2f} s")
    assert 9.5 < t <= 10.5
    t = await seconds_in(dut, RED, YELLOW)
    dut._log.info(f"Farm yellow for {t:.2f} s")
    assert 2.5 < t <= 3.5
    assert lights(dut) == (GREEN, RED)

    # car still waiting: highway must still get the 5 s minimum green (sec_left counts 5..1)
    assert sec_left(dut) == 5
    t = await seconds_in(dut, GREEN, RED)
    dut._log.info(f"Car waiting: highway green held for {t:.2f} s (minimum green)")
    assert 4.5 < t <= 5.5
    assert lights(dut) == (YELLOW, RED)
    dut._log.info("Full cycle matches the A20 timing")
