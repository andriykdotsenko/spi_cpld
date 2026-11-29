# spi_cpld

SPI master (Mode 0) written in SystemVerilog for the Altera MAX II EPM570 CPLD. Tested on hardware with a MOSI → MISO loopback, a 7-segment display and an oscilloscope.



https://github.com/user-attachments/assets/97e99c61-d9cc-45c6-b06e-5a5475007cb2



## Features

- SPI Mode 0 (CPOL = 0, CPHA = 0), MSB first
- Full-duplex: one byte goes out on MOSI while one byte comes in on MISO
- Parameters: `CLK_FREQ`, `SCLK_FREQ` (default 1 MHz), `WIDTH` (default 8 bits, e.g. 16 for MAX7219 commands)
- `start` / `busy` / `done` handshake
- Demo: every second the board sends the next digit `0`–`9`, receives it back through the loopback wire and shows it on a 7-segment display

## How it works

```
CS    ‾‾\____________________________________/‾‾
SCLK  ____/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\_/‾\______
MOSI  ==X D7 X D6 X D5 X D4 X D3 X D2 X D1 X D0 X==
            ↑ slave samples on the rising edge
          master changes MOSI on the falling edge
```

- `CS` goes low, then the master toggles `SCLK` every `CLK_FREQ / (2 · SCLK_FREQ)` = 25 clock cycles
- Rising edge: the MISO bit is captured
- Falling edge: the shift register moves left, the next bit appears on MOSI
- After `WIDTH` bits `CS` goes high and `done` pulses for one clock

## Modules

| Module | Purpose |
|---|---|
| `spi_master` | FSM `IDLE → TRANSFER`, SCLK generator, shift register (PISO on MOSI, SIPO from MISO) |
| `clk_div` | 50 MHz → 1 Hz tick |
| `seg7_decoder` | 4-bit digit → 7-segment pattern (common anode) |
| `spi` | top level: digit counter, starts a transfer every second, shows the received digit |

## Hardware

- Board: Altera MAX II EPM570T100, 50 MHz oscillator on PIN_64
- Loopback: a jumper wire between `mosi` (PIN_47) and `miso` (PIN_49)
- `SCLK` is not used by the loopback itself; it is brought out for the oscilloscope and for real SPI slaves
- One common-anode 7-segment display with current-limiting resistors
- The board was powered from an Arduino board, used only as a power source (no data connection), because a separate power cable for the CPLD board was not available at the time
- `cs` uses PIN_51, which also drives an on-board LED, so the LED blinks with every transfer

### Pin assignments

| Signal | Pin |
|---|---|
| `clk` | PIN_64 |
| `sclk` | PIN_43 |
| `mosi` | PIN_47 |
| `miso` | PIN_49 |
| `cs` | PIN_51 |
| `seg[6:0]` | PIN_58, 57, 56, 55, 54, 53, 52 (bit 6 → bit 0) |

## Build

1. Open `spi.qpf` in Quartus II 13.0 Web Edition
2. Top-level entity: `spi`
3. Compile, then program the `.sof` through the USB-Blaster

## Results on hardware

- With the jumper the display counts `0 → 9` once per second: every byte comes back unchanged
- Without the jumper the display stops counting, which shows the data really goes through the wire

**Oscilloscope:** SPI signals during one transfer at 1 µs/div (SCLK = 1 MHz). The demo video shows the display counting `0 → 9` while the transfers run.

![SPI frame](images/spi_frame.png)

## Limitations

- Only Mode 0 is implemented (no CPOL/CPHA parameters yet)
- One slave select line
- Tested with loopback only; next step is a real slave (MAX7219 8-digit display, MCP3201 ADC)
