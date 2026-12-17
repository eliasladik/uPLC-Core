# uPLC-Core

**Languages:** English | [Česky](README.cs.md)

[![Blocks](https://img.shields.io/badge/function%20blocks-24-blue)](#function-blocks)
[![IEC 61131-3](https://img.shields.io/badge/IEC%2061131--3-Structured%20Text-2ea44f)](#compatibility)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](LICENSE)

A native **OpenPLC Editor v4 (`plc-library`)** & **MatIEC-compatible IEC 61131-3 Structured Text (ST)** Function Block library engineered specifically for **OpenPLC running on microcontrollers** (Arduino, ESP32, RP2040, STM32) and compact industrial nodes.

Microcontrollers typically suffer from noisy ADCs, bouncing switches, tight RAM, unguarded actuators, and fragile links. This collection packages **24 drop-in Function Blocks** covering debouncing, signal conditioning, PID & motor control, safety watchdogs, process sequencing, and Modbus bit-packing — with **zero arrays**, **no `//` comments**, and **pure ASCII `.st` code**.

---

## Documentation

- **English:** [API Reference](docs/en/API_REFERENCE.md) · [Integration Guide](docs/en/INTEGRATION_GUIDE.md)
- **Česky:** [README (CS)](README.cs.md) · [Referenční příručka API](docs/cs/API_REFERENCE.md) · [Průvodce integrací](docs/cs/INTEGRATION_GUIDE.md)

---

## Function Blocks

### I/O & User Interface

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_BlinkPattern`](docs/en/API_REFERENCE.md#fb_blinkpattern) | Asymmetric pulse/blink generator for LEDs, buzzers, and cycling. | [`pous/function-blocks/FB_BlinkPattern.st`](pous/function-blocks/FB_BlinkPattern.st) |
| [`FB_ButtonCtrl`](docs/en/API_REFERENCE.md#fb_buttonctrl) | Symmetric debounce with short-press and long-press detection. | [`pous/function-blocks/FB_ButtonCtrl.st`](pous/function-blocks/FB_ButtonCtrl.st) |
| [`FB_QuadEncoder`](docs/en/API_REFERENCE.md#fb_quadencoder) | Gray-code quadrature encoder decoder for rotary UI dials. | [`pous/function-blocks/FB_QuadEncoder.st`](pous/function-blocks/FB_QuadEncoder.st) |

### Signal Conditioning & Sensors

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_AnalogScaleFilter`](docs/en/API_REFERENCE.md#fb_analogscalefilter) | Linear analog scaling with exponential moving average (EMA) filter. | [`pous/function-blocks/FB_AnalogScaleFilter.st`](pous/function-blocks/FB_AnalogScaleFilter.st) |
| [`FB_LinearLUT5`](docs/en/API_REFERENCE.md#fb_linearlut5) | 5-point piecewise linear lookup table (LUT) for nonlinear sensors. | [`pous/function-blocks/FB_LinearLUT5.st`](pous/function-blocks/FB_LinearLUT5.st) |
| [`FB_Median3`](docs/en/API_REFERENCE.md#fb_median3) | 3-sample median filter to reject isolated sensor spikes. | [`pous/function-blocks/FB_Median3.st`](pous/function-blocks/FB_Median3.st) |
| [`FB_SensorDiag`](docs/en/API_REFERENCE.md#fb_sensordiag) | Sensor open/short wire and frozen-reading diagnostics with fallback. | [`pous/function-blocks/FB_SensorDiag.st`](pous/function-blocks/FB_SensorDiag.st) |

### Control & Actuators

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_AnalogToServo`](docs/en/API_REFERENCE.md#fb_analogtoservo) | Angle-to-PWM duty converter for standard RC hobby servos. | [`pous/function-blocks/FB_AnalogToServo.st`](pous/function-blocks/FB_AnalogToServo.st) |
| [`FB_HysteresisRelay`](docs/en/API_REFERENCE.md#fb_hysteresisrelay) | Thermostat / on-off controller with hysteresis and anti-short-cycle timers. | [`pous/function-blocks/FB_HysteresisRelay.st`](pous/function-blocks/FB_HysteresisRelay.st) |
| [`FB_LeadLag2`](docs/en/API_REFERENCE.md#fb_leadlag2) | Dual-unit lead/lag alternation, boost staging, and failover. | [`pous/function-blocks/FB_LeadLag2.st`](pous/function-blocks/FB_LeadLag2.st) |
| [`FB_MotorHBridge`](docs/en/API_REFERENCE.md#fb_motorhbridge) | Safe DC motor H-bridge driver with dead-time, limits, and interlock. | [`pous/function-blocks/FB_MotorHBridge.st`](pous/function-blocks/FB_MotorHBridge.st) |
| [`FB_MotorPwmBoost`](docs/en/API_REFERENCE.md#fb_motorpwmboost) | PWM scaler with deadband compensation and startup kick-start pulse. | [`pous/function-blocks/FB_MotorPwmBoost.st`](pous/function-blocks/FB_MotorPwmBoost.st) |
| [`FB_RampGen`](docs/en/API_REFERENCE.md#fb_rampgen) | Asymmetric rate limiter / soft-start and soft-stop ramp generator. | [`pous/function-blocks/FB_RampGen.st`](pous/function-blocks/FB_RampGen.st) |
| [`FB_SimplePID`](docs/en/API_REFERENCE.md#fb_simplepid) | PID controller with derivative-on-measurement, anti-windup, and bumpless manual mode. | [`pous/function-blocks/FB_SimplePID.st`](pous/function-blocks/FB_SimplePID.st) |
| [`FB_SlowPWM`](docs/en/API_REFERENCE.md#fb_slowpwm) | Time-proportioned slow PWM output for SSRs, heaters, and relays. | [`pous/function-blocks/FB_SlowPWM.st`](pous/function-blocks/FB_SlowPWM.st) |

### Safety & Diagnostics

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_AlarmLatch`](docs/en/API_REFERENCE.md#fb_alarmlatch) | Industrial alarm latch with on-delay debounce and rising-edge ACK. | [`pous/function-blocks/FB_AlarmLatch.st`](pous/function-blocks/FB_AlarmLatch.st) |
| [`FB_CommWatchdog`](docs/en/API_REFERENCE.md#fb_commwatchdog) | Heartbeat communication watchdog with fail-safe latch. | [`pous/function-blocks/FB_CommWatchdog.st`](pous/function-blocks/FB_CommWatchdog.st) |
| [`FB_RuntimeCounter`](docs/en/API_REFERENCE.md#fb_runtimecounter) | Drift-free operating hour counter with preload and service alert. | [`pous/function-blocks/FB_RuntimeCounter.st`](pous/function-blocks/FB_RuntimeCounter.st) |
| [`FB_StallDetect`](docs/en/API_REFERENCE.md#fb_stalldetect) | Actuator stall and missing-feedback protection with safe cutoff. | [`pous/function-blocks/FB_StallDetect.st`](pous/function-blocks/FB_StallDetect.st) |

### Process Control & Scheduling

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_FlowTotalizer`](docs/en/API_REFERENCE.md#fb_flowtotalizer) | Dual-mode flow totalizer and batch doser (pulse or rate). | [`pous/function-blocks/FB_FlowTotalizer.st`](pous/function-blocks/FB_FlowTotalizer.st) |
| [`FB_StepSeq`](docs/en/API_REFERENCE.md#fb_stepseq) | Step sequencer with jump support and per-step timeout watchdog. | [`pous/function-blocks/FB_StepSeq.st`](pous/function-blocks/FB_StepSeq.st) |
| [`FB_TimeWindow`](docs/en/API_REFERENCE.md#fb_timewindow) | Daily/weekly time window scheduler supporting overnight windows. | [`pous/function-blocks/FB_TimeWindow.st`](pous/function-blocks/FB_TimeWindow.st) |

### Communications & Modbus

| Block | Description | File |
| :--- | :--- | :--- |
| [`FB_Pack8`](docs/en/API_REFERENCE.md#fb_pack8) | Packs 8 BOOL flags into a single UINT byte (0..255). | [`pous/function-blocks/FB_Pack8.st`](pous/function-blocks/FB_Pack8.st) |
| [`FB_Unpack8`](docs/en/API_REFERENCE.md#fb_unpack8) | Unpacks the low or high byte of a UINT register into 8 BOOL outputs. | [`pous/function-blocks/FB_Unpack8.st`](pous/function-blocks/FB_Unpack8.st) |

---

## Ready-to-Study Examples

Complete example `PROGRAM` files showing how to chain multiple blocks together:

| Example | Demonstrated Chain |
| :--- | :--- |
| [`examples/EX_ThermalPID_SSR.st`](examples/EX_ThermalPID_SSR.st) | `FB_Median3` → `FB_SensorDiag` → `FB_AnalogScaleFilter` → `FB_SimplePID` → `FB_SlowPWM` + `FB_CommWatchdog` + `FB_AlarmLatch` |
| [`examples/EX_Dosing_Modbus.st`](examples/EX_Dosing_Modbus.st) | `FB_Unpack8` + `FB_ButtonCtrl` → `FB_FlowTotalizer` + `FB_StallDetect` + `FB_AlarmLatch` → `FB_Pack8` |
| [`examples/EX_ServoEncoder.st`](examples/EX_ServoEncoder.st) | `FB_QuadEncoder` + `FB_ButtonCtrl` → `FB_RampGen` → `FB_AnalogToServo` |
| [`examples/EX_LeadLag_Conveyor.st`](examples/EX_LeadLag_Conveyor.st) | `FB_TimeWindow` → `FB_LeadLag2` + 2× `FB_RuntimeCounter` + `FB_StepSeq` |

---

## Repository Structure

```text
uPLC-Core/
├── project.json                       # OpenPLC Editor v4 library manifest (type: plc-library)
├── library.json                       # Library metadata (namespace: uplc_core, v1.0.0)
├── pous/
│   ├── function-blocks/               # All 24 flat FB_*.st files (native OpenPLC layout)
│   ├── functions/                     # Reserved (empty)
│   └── programs/                      # Reserved (empty — library project)
├── datatypes/                         # Reserved (empty)
├── devices/
│   ├── configuration.json             # OpenPLC Simulator default config
│   ├── pin-mapping.json               # Empty pin map
│   ├── remote/                        # Reserved (empty)
│   └── servers/                       # Reserved (empty)
├── build/                             # Target folder for Build -> Build Library (.stlib)
├── dist/
│   └── uPLC-Core_all.st               # All 24 FBs combined in one file (v3 / copy-paste)
├── examples/                          # 4 end-to-end ST example programs
├── docs/
│   ├── en/                            # API Reference & Integration Guide (EN)
│   └── cs/                            # API Reference & Integration Guide (CS)
├── tools/
│   └── validate_st.py                 # Sanity checker for .st files & OpenPLC JSONs
├── README.md                          # English documentation entry point
├── README.cs.md                       # Czech documentation entry point
├── LICENSE                            # MIT License
├── CHANGELOG.md                       # Release history
├── CONTRIBUTING.md                    # Contribution guide (EN / CS)
└── .gitignore
```

---

## Quick Start

1. Open the `uPLC-Core/` folder directly in **OpenPLC Editor v4** (**Open Project**).
2. Run **Build → Build Library** to generate `build/uPLC-Core.stlib` using your editor's bundled **STruC++** compiler.
3. In your PLC project, go to **+ Manage libraries… → Add from file…**, select `build/uPLC-Core.stlib`, and enable **`uPLC-Core`** under **Project Libraries**.
4. For **OpenPLC Editor v3 (MatIEC)** or manual copy-paste, grab individual files in `pous/function-blocks/FB_*.st` or the single bundle [`dist/uPLC-Core_all.st`](dist/uPLC-Core_all.st). See [Integration Guide](docs/en/INTEGRATION_GUIDE.md).
5. Optional: validate `.st` syntax and OpenPLC JSON metadata locally:
   ```bash
   python3 tools/validate_st.py
   ```

---

## Compatibility

- **Primary target:** OpenPLC Editor v4 (`plc-library` / `.stlib` via STruC++) & OpenPLC Editor v3 (MatIEC)
- **MCUs:** ESP32, RP2040, STM32, Arduino AVR (Uno/Nano/Mega), plus Linux/Raspberry Pi runtimes
- **Language:** Pure IEC 61131-3 Structured Text (ASCII-only, `(* ... *)` comments, no `TIME_TO_REAL`)

---

## License

Released under the [MIT License](LICENSE). Copyright (c) 2026 Ladislav Eliáš (`eliasladik`).
