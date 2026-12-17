# Integration Guide — uPLC-Core

[Česká verze](../cs/INTEGRATION_GUIDE.md) | [Back to README](../../README.md) | [API Reference](API_REFERENCE.md)

Practical guide for opening, building, and deploying **uPLC-Core** in **OpenPLC Editor v4** (native `plc-library` / `.stlib` workflow) as well as **OpenPLC Editor v3** (classic MatIEC workflow).

---

## 1. Using uPLC-Core in OpenPLC Editor v4 (Native Library Project)

This repository **is** a valid OpenPLC Editor v4 `plc-library` project (`project.json` with `"type": "plc-library"` and `library.json` with namespace `uplc_core`).

### Option A — Build the `.stlib` archive locally (recommended)
1. Clone or extract this repository into a folder named `uPLC-Core`.
2. In **OpenPLC Editor v4**, choose **Open Project** and select the `uPLC-Core` folder.
3. Verify all 24 Function Blocks appear under **Function Blocks** in the project tree (loaded directly from `pous/function-blocks/FB_*.st`).
4. Run **Build → Build Library** to compile `build/uPLC-Core.stlib` using the editor's bundled **STruC++** compiler.
5. In your target PLC project, open **+ Manage libraries… → System Libraries → + → Add from file…** and pick `build/uPLC-Core.stlib`.
6. Switch to **Project Libraries** and enable **`uPLC-Core`** for your project.

> **Why is `build/uPLC-Core.stlib` not pre-compiled in Git?**
> OpenPLC `.stlib` archives embed STruC++-generated C++17 classes (`chunks`) tied to the exact compiler and standard-library runtime version shipped with your OpenPLC Editor. Building it once via **Build → Build Library** guarantees 100% version fidelity — and you can attach the compiled `uPLC-Core.stlib` to each **GitHub Release** for one-click import.

### Option B — Import individual `.st` blocks (OpenPLC Editor v3 & v4)
- **OpenPLC Editor v4:** Create a new **Function Block** (`ST`), switch the variable editor to **raw text**, paste `VAR_INPUT` / `VAR_OUTPUT` / `VAR` blocks, and paste the body.
- **OpenPLC Editor v3 (MatIEC):** Right-click **Function Blocks → Add → POU** (`Function Block`, `ST`), enter `VAR_INPUT` / `VAR_OUTPUT` / `VAR` rows in the top variable table, and paste only the body code between the last `END_VAR` and `END_FUNCTION_BLOCK`.

> **Tip:** Single-file bundle [`dist/uPLC-Core_all.st`](../../dist/uPLC-Core_all.st) contains all 24 blocks in one file for quick browsing or copy-paste.

---

## 2. Analog Input Ranges (`%IW`) & PWM Ranges (`%QW`)

OpenPLC's hardware abstraction layer (HAL) maps analog and PWM words differently depending on board and OpenPLC version:

| Target / Layer | Typical `%IW` Raw Range | `RawMax` for `FB_AnalogScaleFilter` | Typical `%QW` PWM `MaxPwmRaw` |
| :--- | :--- | :--- | :--- |
| Arduino AVR (Uno/Nano/Mega) | `0 .. 1023` or `0 .. 65535` (HAL) | `1023.0` or `65535.0` | `255` or `65535` |
| ESP32 | `0 .. 4095` or `0 .. 65535` (HAL) | `4095.0` or `65535.0` | `255` / `1023` / `65535` |
| RP2040 / STM32 | `0 .. 4095` or `0 .. 65535` (HAL) | `4095.0` or `65535.0` | `65535` |

Always check the actual value of `%IW0` in the OpenPLC debugger before locking in `RawMax`, `LowFaultLim`, or `HighFaultLim`. If your project declares `%IW` as `INT` instead of `UINT`, change `RawVal` to `INT` and `UINT_TO_REAL` to `INT_TO_REAL` inside `FB_AnalogScaleFilter`.

---

## 3. Task Cycle Time (`INTERVAL`) and `DtSec`

Several blocks (`FB_SimplePID`, `FB_SlowPWM`, `FB_RampGen`, `FB_RuntimeCounter`, `FB_FlowTotalizer`) accept a `DtSec : REAL` parameter to avoid non-portable `TIME_TO_REAL` conversions across compilers.

- Set `DtSec` **exactly** equal to your cyclic task `INTERVAL` converted to seconds:
  - `T#5ms`  → `DtSec := 0.005` (good for `FB_QuadEncoder`)
  - `T#20ms` → `DtSec := 0.02`
  - `T#50ms` → `DtSec := 0.05` (recommended default for general MCU projects)
  - `T#100ms` → `DtSec := 0.1`
- Never configure timer parameters (`DebounceTime`, `TimeOn`, `KickTime`, etc.) shorter than your task interval.

---

## 4. Recommended Signal Processing Chain

For noisy real-world analog sensors (thermistors, pressure transducers, potentiometers), chain the blocks in this order:

```text
%IW (ADC)
   │
   ▼
FB_Median3            (strips single-scan EMI / echo spikes)
   │
   ▼
FB_SensorDiag         (catches wire break, short circuit, or frozen reading)
   │
   ▼
FB_LinearLUT5         (optional nonlinear conversion, e.g. NTC -> °C)
   │  OR
FB_AnalogScaleFilter  (linear scaling + EMA low-pass smoothing)
   │
   ▼
FB_SimplePID / FB_HysteresisRelay
```

### Example: 10k NTC Thermistor Calibration for `FB_LinearLUT5`

Circuit: `3.3V ──[10k fixed]──┬──[10k NTC (Beta=3950)]── GND` (ADC node to 12-bit ESP32/STM32 pin).
Because NTC resistance drops as temperature rises, higher temperature produces lower ADC counts. Remember `X0..X4` **must be strictly ascending**:

| Point | ADC Count (`X`) | Temp (`Y`, °C) | NTC Resistance (Ω) |
| :--- | :--- | :--- | :--- |
| Point 0 | `267.0` | `100.0` | `697.5` |
| Point 1 | `531.6` | `75.0` | `1491.7` |
| Point 2 | `1081.4` | `50.0` | `3588.2` |
| Point 3 | `2047.5` | `25.0` | `10000.0` |
| Point 4 | `3156.2` | `0.0` | `33620.6` |

> **Note:** On ESP32, the ADC is noticeably nonlinear near `0` and `4095`. For best accuracy between 0 and 100 °C, measure or calibrate your actual divider readings with a known reference thermometer.

---

## 5. Packing a Full 16-bit Modbus Register

Use two `FB_Pack8` instances to pack 16 status/alarm flags into one `%MW` holding register, and two `FB_Unpack8` instances on the receiving side:

```st
(* Sending 16 bits into Modbus register %MW0 *)
PackLow(B0 := Run1, B1 := Run2, B2 := PumpOk, B3 := ValveOpen,
        B4 := AutoMode, B5 := BatchDone, B6 := CommOK, B7 := Ready);
PackHigh(B0 := AlmTemp, B1 := AlmWire, B2 := AlmStall, B3 := AlmComm,
         B4 := AlmSeq, B5 := ServiceWarn, B6 := FALSE, B7 := FALSE);

ModbusStatusReg := PackLow.OutReg + (PackHigh.OutReg * 256);

(* Receiving 16 bits from Modbus register %MW1 *)
UnpackLow(Enable := TRUE, InReg := ModbusCmdReg, UseHighByte := FALSE, ClearOnDisable := TRUE);
UnpackHigh(Enable := TRUE, InReg := ModbusCmdReg, UseHighByte := TRUE, ClearOnDisable := TRUE);
```

This integrates cleanly with SCADA tools such as **FUXA**, **Node-RED**, **Home Assistant**, or Python `pymodbus`.

---

## 6. STruC++ & MatIEC Portability Rules

All blocks in this repository follow strict IEC 61131-3 portability rules:
- `FUNCTION_BLOCK <Name>` on line 1, matching the filename `<Name>.st`.
- Pure ASCII encoding (no non-ASCII bytes in `.st` code or comments).
- Only standard `(* ... *)` comments — never `//`.
- No `ARRAY` variables inside FBs (easy entry in both OpenPLC Editor v3 and v4).
- No `TIME_TO_REAL` / `REAL_TO_TIME` conversions.
- Pure integer arithmetic (`/` and `MOD`) in `FB_Pack8`, `FB_Unpack8`, and `FB_TimeWindow`.
- Dependencies limited strictly to standard IEC FBs (`TON`, `R_TRIG`, `F_TRIG`) from `iec-standard-fb`.
- Example `PROGRAM` files live in `examples/`, **not** `pous/programs/`, keeping the `plc-library` project clean for **Build → Build Library**.

Run the bundled sanity checker after any edit:

```bash
python3 tools/validate_st.py
```

---

## 7. Frequently Asked Questions

**Why isn't `FB_AnalogToServo` moving the servo smoothly?**
Verify that the physical pin's hardware PWM runs at **50 Hz** (20 ms period). Default Arduino frequencies (490 Hz / 980 Hz / 5 kHz) are too fast for RC servos unless the target pin timer is configured for 50 Hz.

**Why does `FB_QuadEncoder` or `FB_FlowTotalizer` miss pulses?**
Both blocks sample inputs in software inside the PLC cyclic task without hardware interrupts. Keep your task interval short (`T#5ms`-`T#10ms`) for hand encoders or slow water meters, or implement fast counting in a board-level C/interrupt block.

**Why do `FB_RuntimeCounter` / `FB_FlowTotalizer` reset on power loss?**
Standard MCU SRAM clears on reboot. Periodically mirror `TotalSec` / `PulseCount` over Modbus to a server (Home Assistant, Node-RED, SCADA) or EEPROM/FRAM, and pulse `LoadEn` once after boot to restore the counter.
