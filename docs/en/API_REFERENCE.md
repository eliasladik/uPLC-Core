# API Reference — uPLC-Core v1.0.0

[Česká verze](../cs/API_REFERENCE.md) | [Back to README](../../README.md) | [Integration Guide](INTEGRATION_GUIDE.md)

Complete pin-by-pin reference for all **24 IEC 61131-3 Structured Text Function Blocks**. Tables are parsed directly from the `.st` source files.

## Table of Contents

- **I/O & User Interface**
  - [`FB_BlinkPattern`](#fb_blinkpattern)
  - [`FB_ButtonCtrl`](#fb_buttonctrl)
  - [`FB_QuadEncoder`](#fb_quadencoder)
- **Signal Conditioning & Sensors**
  - [`FB_AnalogScaleFilter`](#fb_analogscalefilter)
  - [`FB_LinearLUT5`](#fb_linearlut5)
  - [`FB_Median3`](#fb_median3)
  - [`FB_SensorDiag`](#fb_sensordiag)
- **Control & Actuators**
  - [`FB_AnalogToServo`](#fb_analogtoservo)
  - [`FB_HysteresisRelay`](#fb_hysteresisrelay)
  - [`FB_LeadLag2`](#fb_leadlag2)
  - [`FB_MotorHBridge`](#fb_motorhbridge)
  - [`FB_MotorPwmBoost`](#fb_motorpwmboost)
  - [`FB_RampGen`](#fb_rampgen)
  - [`FB_SimplePID`](#fb_simplepid)
  - [`FB_SlowPWM`](#fb_slowpwm)
- **Safety & Diagnostics**
  - [`FB_AlarmLatch`](#fb_alarmlatch)
  - [`FB_CommWatchdog`](#fb_commwatchdog)
  - [`FB_RuntimeCounter`](#fb_runtimecounter)
  - [`FB_StallDetect`](#fb_stalldetect)
- **Process Control & Scheduling**
  - [`FB_FlowTotalizer`](#fb_flowtotalizer)
  - [`FB_StepSeq`](#fb_stepseq)
  - [`FB_TimeWindow`](#fb_timewindow)
- **Communications & Modbus**
  - [`FB_Pack8`](#fb_pack8)
  - [`FB_Unpack8`](#fb_unpack8)

---

## I/O & User Interface

### `FB_BlinkPattern`

**Asymmetric pulse/blink generator for LEDs, buzzers, and cycling.**

- **Source:** [`pous/function-blocks/FB_BlinkPattern.st`](../../pous/function-blocks/FB_BlinkPattern.st)

Immediately drives `Q` to `TRUE` on the rising edge of `Enable`, then alternates cleanly between `TimeOn` and `TimeOff`. Turning `Enable` off resets both internal timers immediately.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | — | Enables blinking; starts immediately ON on rising edge |
| `TimeOn` | `TIME` | `T#500ms` | Output ON duration |
| `TimeOff` | `TIME` | `T#500ms` | Output OFF duration |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Pulsed output signal |

> **Note:** Choose `TimeOn` and `TimeOff` as multiples of your task interval (e.g. for a `T#50ms` task use `T#100ms`, `T#250ms`, `T#500ms`, etc.).

### `FB_ButtonCtrl`

**Symmetric debounce with short-press and long-press detection.**

- **Source:** [`pous/function-blocks/FB_ButtonCtrl.st`](../../pous/function-blocks/FB_ButtonCtrl.st)

Filters mechanical contact bounce on both rising and falling edges using a single GPIO input. The `ShortPulse` fires only on release if `LongPressTime` was not reached, preventing double actions between short and long press handlers.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `BtnIn` | `BOOL` | — | Raw digital button input |
| `DebounceTime` | `TIME` | `T#30ms` | Symmetric press/release debounce duration |
| `LongPressTime` | `TIME` | `T#1000ms` | Hold duration required to trigger long press |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `State` | `BOOL` | — | Debounced current button level |
| `ShortPulse` | `BOOL` | — | 1-scan pulse emitted on release after a short press |
| `LongPulse` | `BOOL` | — | 1-scan pulse emitted once when long press is reached |
| `LongActive` | `BOOL` | — | TRUE while the button stays held after long press |

> **Note:** Keep `DebounceTime` and `LongPressTime` greater than or equal to the PLC task interval (typically 20-50 ms). For active-low buttons (internal pull-up), pass `NOT %IX0.0` into `BtnIn`.

### `FB_QuadEncoder`

**Gray-code quadrature encoder decoder for rotary UI dials.**

- **Source:** [`pous/function-blocks/FB_QuadEncoder.st`](../../pous/function-blocks/FB_QuadEncoder.st)

Evaluates the complete 4-bit state transition table between `ChA` and `ChB`, ignoring invalid double jumps and single-wire bounce. `Divisor = 4` maps one full mechanical detent (e.g. EC11) to one count step; `Divisor = 1` gives full 4x resolution.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables counting (state tracking continues when FALSE) |
| `ChA` | `BOOL` | — | Encoder channel A input |
| `ChB` | `BOOL` | — | Encoder channel B input |
| `InvertDir` | `BOOL` | `FALSE` | Reverses counting direction |
| `Divisor` | `INT` | `4` | Quadrature transitions per output step (4 = EC11 detent) |
| `MinPos` | `INT` | `0` | Lower position clamp |
| `MaxPos` | `INT` | `100` | Upper position clamp |
| `LoadEn` | `BOOL` | `FALSE` | Rising edge loads `LoadPos` into position counter |
| `LoadPos` | `INT` | `0` | Preset position value |
| `Reset` | `BOOL` | `FALSE` | Resets position to 0 (clamped to MinPos..MaxPos) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Position` | `INT` | — | Current clamped integer position |
| `StepUp` | `BOOL` | — | 1-scan pulse on increment |
| `StepDown` | `BOOL` | — | 1-scan pulse on decrement |
| `AtMin` | `BOOL` | — | TRUE when `Position <= MinPos` |
| `AtMax` | `BOOL` | — | TRUE when `Position >= MaxPos` |

> **Note:** Scan-based decoding without hardware interrupts. Designed for hand-operated encoders with a fast cyclic task (`T#5ms`-`T#10ms`), not high-RPM motor shaft encoders.

---

## Signal Conditioning & Sensors

### `FB_AnalogScaleFilter`

**Linear analog scaling with exponential moving average (EMA) filter.**

- **Source:** [`pous/function-blocks/FB_AnalogScaleFilter.st`](../../pous/function-blocks/FB_AnalogScaleFilter.st)

Converts raw unsigned integer ADC readings to engineering units while applying a RAM-friendly single-multiply EMA low-pass filter (no sample arrays required). Initializes directly to the first measured reading on boot.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `RawVal` | `UINT` | — | Raw integer value from `%IW` input |
| `RawMin` | `REAL` | `0.0` | Lower raw ADC bound |
| `RawMax` | `REAL` | `4095.0` | Upper raw ADC bound (1023 / 4095 / 65535) |
| `EngMin` | `REAL` | `0.0` | Lower engineering unit bound |
| `EngMax` | `REAL` | `100.0` | Upper engineering unit bound |
| `Alpha` | `REAL` | `0.2` | EMA smoothing factor (0.05 = strong, 1.0 = off) |
| `Clamp` | `BOOL` | `TRUE` | Clamp normalized output to `0..1` (`EngMin..EngMax`) |
| `Reset` | `BOOL` | `FALSE` | Jump filter directly to current reading |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Scaled and filtered value in engineering units |
| `Percent` | `REAL` | — | Filtered normalized value in `0..100 %` |
| `Error` | `BOOL` | — | TRUE when `RawMax = RawMin` |

> **Note:** If your analog input tag is declared as `INT` instead of `UINT`, change `RawVal` to `INT` and `UINT_TO_REAL` to `INT_TO_REAL`. Check `Error` for `RawMax = RawMin`.

### `FB_LinearLUT5`

**5-point piecewise linear lookup table (LUT) for nonlinear sensors.**

- **Source:** [`pous/function-blocks/FB_LinearLUT5.st`](../../pous/function-blocks/FB_LinearLUT5.st)

Performs piecewise linear interpolation across 5 breakpoints without expensive `LOG` or `POW` math. Ideal for NTC thermistors, tank volume curves, and infrared distance sensors. `X0..X4` must be strictly ascending; `Y0..Y4` may ascend or descend.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `InX` | `REAL` | — | Input value to interpolate |
| `X0` | `REAL` | `0.0` | Breakpoint X0 (strictly ascending) |
| `X1` | `REAL` | `1024.0` | Breakpoint X1 |
| `X2` | `REAL` | `2048.0` | Breakpoint X2 |
| `X3` | `REAL` | `3072.0` | Breakpoint X3 |
| `X4` | `REAL` | `4095.0` | Breakpoint X4 |
| `Y0` | `REAL` | `0.0` | Output value Y0 at X0 |
| `Y1` | `REAL` | `25.0` | Output value Y1 at X1 |
| `Y2` | `REAL` | `50.0` | Output value Y2 at X2 |
| `Y3` | `REAL` | `75.0` | Output value Y3 at X3 |
| `Y4` | `REAL` | `100.0` | Output value Y4 at X4 |
| `Clamp` | `BOOL` | `TRUE` | TRUE clamps to Y0/Y4; FALSE extrapolates linearly |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutY` | `REAL` | — | Interpolated output value |
| `OutOfRange` | `BOOL` | — | TRUE when `InX < X0` or `InX > X4` |
| `Error` | `BOOL` | — | TRUE if `X0..X4` are not strictly ascending |

> **Note:** See `INTEGRATION_GUIDE.md` for a ready-to-use 10k NTC thermistor calibration example on a 12-bit ESP32 ADC.

### `FB_Median3`

**3-sample median filter to reject isolated sensor spikes.**

- **Source:** [`pous/function-blocks/FB_Median3.st`](../../pous/function-blocks/FB_Median3.st)

Maintains the last three input samples and outputs the middle value. Completely eliminates single-scan spikes from contactor switching or ultrasonic echoes without smearing step edges like an EMA filter.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `InVal` | `REAL` | — | Input signal sample |
| `Reset` | `BOOL` | `FALSE` | Re-initializes all 3 samples to current `InVal` |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Median of the last 3 samples |

> **Note:** Initializes all three buffer slots to the first sample on startup or `Reset` to avoid a startup dip to zero.

### `FB_SensorDiag`

**Sensor open/short wire and frozen-reading diagnostics with fallback.**

- **Source:** [`pous/function-blocks/FB_SensorDiag.st`](../../pous/function-blocks/FB_SensorDiag.st)

Detects out-of-range faults below `LowFaultLim` or above `HighFaultLim` after `RangeDelay`, plus optionally detects stuck/frozen readings that change by less than `MinDelta` over `StuckTime`. Replaces `OutVal` with `SafeValue` during any active fault.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables diagnostics; passes `Val` directly when FALSE |
| `Val` | `REAL` | — | Measured sensor value to monitor |
| `LowFaultLim` | `REAL` | `10.0` | Lower valid limit (e.g. wire break / short) |
| `HighFaultLim` | `REAL` | `4085.0` | Upper valid limit (saturation / open pull-up) |
| `RangeDelay` | `TIME` | `T#500ms` | Delay before latching out-of-range fault |
| `EnableStuckCheck` | `BOOL` | `FALSE` | Enable frozen-value detection |
| `MinDelta` | `REAL` | `1.0` | Minimum change required to reset stuck timer |
| `StuckTime` | `TIME` | `T#60s` | Duration without change before `FaultStuck` triggers |
| `SafeValue` | `REAL` | `0.0` | Fallback output value substituted during a fault |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Original `Val` when healthy, otherwise `SafeValue` |
| `FaultLow` | `BOOL` | — | Low limit fault active |
| `FaultHigh` | `BOOL` | — | High limit fault active |
| `FaultStuck` | `BOOL` | — | Stuck/frozen reading fault active |
| `AnyFault` | `BOOL` | — | Logical OR of all fault flags |

> **Note:** Disable `EnableStuckCheck` for signals that legitimately remain completely constant for long periods (e.g. a stable tank level or idle sensor).

---

## Control & Actuators

### `FB_AnalogToServo`

**Angle-to-PWM duty converter for standard RC hobby servos.**

- **Source:** [`pous/function-blocks/FB_AnalogToServo.st`](../../pous/function-blocks/FB_AnalogToServo.st)

Maps an engineering angle (`MinDeg..MaxDeg`) to pulse widths (`MinPulseMs..MaxPulseMs`) for a given PWM carrier frequency (default 50 Hz / 20 ms period). Supports parking at `HomeDeg` or cutting PWM completely on disable.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables angle tracking |
| `AngleDeg` | `REAL` | `90.0` | Desired servo angle in degrees |
| `HomeDeg` | `REAL` | `90.0` | Park angle used when disabled and `OffOnDisable = FALSE` |
| `OffOnDisable` | `BOOL` | `TRUE` | TRUE outputs 0 (de-energize); FALSE holds `HomeDeg` |
| `MinDeg` | `REAL` | `0.0` | Minimum mechanical angle |
| `MaxDeg` | `REAL` | `180.0` | Maximum mechanical angle |
| `MinPulseMs` | `REAL` | `0.5` | Pulse width at `MinDeg` (ms) |
| `MaxPulseMs` | `REAL` | `2.5` | Pulse width at `MaxDeg` (ms) |
| `PwmFreqHz` | `REAL` | `50.0` | Hardware PWM carrier frequency (Hz) |
| `PwmMaxRaw` | `UINT` | `65535` | Full-scale integer for target PWM port |
| `Invert` | `BOOL` | `FALSE` | Invert servo direction |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `PwmOut` | `UINT` | — | Computed PWM register value |
| `Clamped` | `BOOL` | — | TRUE when requested angle was clamped to limits |
| `Error` | `BOOL` | — | TRUE on invalid frequency, degree, or pulse configuration |

> **Note:** Make sure the MCU's hardware PWM timer for that pin actually runs at `PwmFreqHz` (e.g. 50 Hz). Default Arduino 490/980 Hz PWM will cause servos to jitter or overheat.

### `FB_HysteresisRelay`

**Thermostat / on-off controller with hysteresis and anti-short-cycle timers.**

- **Source:** [`pous/function-blocks/FB_HysteresisRelay.st`](../../pous/function-blocks/FB_HysteresisRelay.st)

Switches cleanly around setpoint `SP` with total hysteresis width `Hyst` while enforcing minimum ON (`MinOnTime`) and OFF (`MinOffTime`) dwell times. Protects relays and compressors from rapid chattering.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables controller output; forces FALSE when disabled |
| `PV` | `REAL` | — | Process variable (measured value) |
| `SP` | `REAL` | — | Target setpoint |
| `Hyst` | `REAL` | `1.0` | Total hysteresis band width |
| `CoolMode` | `BOOL` | `FALSE` | FALSE = heating (direct), TRUE = cooling (reverse) |
| `MinOnTime` | `TIME` | `T#5s` | Minimum relay ON hold time |
| `MinOffTime` | `TIME` | `T#5s` | Minimum relay OFF dwell time |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Relay/actuator digital output |

> **Note:** Heating mode (`CoolMode = FALSE`): turns ON at `SP - Hyst/2`, OFF at `SP + Hyst/2`. Cooling mode (`CoolMode = TRUE`): inverted.

### `FB_LeadLag2`

**Dual-unit lead/lag alternation, boost staging, and failover.**

- **Source:** [`pous/function-blocks/FB_LeadLag2.st`](../../pous/function-blocks/FB_LeadLag2.st)

Distributes wear evenly across two pumps, fans, or compressors by swapping the lead unit on each new `CmdRun` rising edge. Automatically fails over to the healthy standby unit on fault and runs both when `BoostReq` is asserted.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Master enable for both outputs |
| `CmdRun` | `BOOL` | — | Demand to run at least one unit |
| `BoostReq` | `BOOL` | `FALSE` | Demand to run both healthy units simultaneously |
| `Fault1` | `BOOL` | `FALSE` | Fault status of unit 1 |
| `Fault2` | `BOOL` | `FALSE` | Fault status of unit 2 |
| `AutoSwap` | `BOOL` | `TRUE` | Swap lead unit on each new start cycle |
| `SwapPulse` | `BOOL` | `FALSE` | Rising edge swaps lead unit manually |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Run1` | `BOOL` | — | Run output for unit 1 |
| `Run2` | `BOOL` | — | Run output for unit 2 |
| `LeadUnit` | `INT` | — | Currently selected lead unit (1 or 2) |
| `BothFault` | `BOOL` | — | TRUE when both units are faulted |

> **Note:** Connect `Run1`/`Run2` to two `FB_RuntimeCounter` instances to track individual wear hours, and feed `Fault1`/`Fault2` from `FB_AlarmLatch`.

### `FB_MotorHBridge`

**Safe DC motor H-bridge driver with dead-time, limits, and interlock.**

- **Source:** [`pous/function-blocks/FB_MotorHBridge.st`](../../pous/function-blocks/FB_MotorHBridge.st)

Prevents shoot-through and current spikes by enforcing `DeadTime` whenever reversing direction, rejecting simultaneous `CmdFwd` and `CmdRev` (`ConflictErr`), and honoring end-stop limit switches.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables motor drive output |
| `CmdFwd` | `BOOL` | — | Run forward command |
| `CmdRev` | `BOOL` | — | Run reverse command |
| `LimitFwd` | `BOOL` | `FALSE` | Forward limit switch active |
| `LimitRev` | `BOOL` | `FALSE` | Reverse limit switch active |
| `SpeedPct` | `REAL` | `100.0` | Speed command (`0.0..100.0 %`) |
| `MaxPwmRaw` | `UINT` | `65535` | Full-scale integer for target PWM port (255/1023/65535) |
| `DeadTime` | `TIME` | `T#200ms` | Mandatory pause before reversing direction |
| `BrakeOnStop` | `BOOL` | `FALSE` | Active brake when stopped (integrated ICs only) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutFwd` | `BOOL` | — | Direction pin IN1 |
| `OutRev` | `BOOL` | — | Direction pin IN2 |
| `PwmOut` | `UINT` | — | Scaled PWM output value |
| `Direction` | `INT` | — | Active direction: 0 = stop, 1 = fwd, -1 = rev |
| `Switching` | `BOOL` | — | TRUE during dead-time reversal pause |
| `ConflictErr` | `BOOL` | — | TRUE if both `CmdFwd` and `CmdRev` are asserted |

> **Note:** WARNING: Set `BrakeOnStop := TRUE` ONLY for integrated H-bridge ICs (e.g. L298N, TB6612, DRV8871) that safely support active short-braking (`IN1 = IN2 = HIGH`), never for raw discrete MOSFET or relay bridges.

### `FB_MotorPwmBoost`

**PWM scaler with deadband compensation and startup kick-start pulse.**

- **Source:** [`pous/function-blocks/FB_MotorPwmBoost.st`](../../pous/function-blocks/FB_MotorPwmBoost.st)

Overcomes static friction of small DC motors and 2/3-wire cooling fans by emitting a `KickPct` pulse for `KickTime` when starting from zero, then linearly mapping active speed commands from `MinRunPct` to `100 %`.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables drive output |
| `SpeedPct` | `REAL` | `0.0` | Requested speed (`0.0..100.0 %`) |
| `DeadbandPct` | `REAL` | `1.0` | Threshold below which motor stays off |
| `MinRunPct` | `REAL` | `30.0` | Minimum active PWM above deadband |
| `KickPct` | `REAL` | `100.0` | Kick-start pulse duty cycle (%) |
| `KickTime` | `TIME` | `T#250ms` | Kick-start pulse duration (`T#0s` disables) |
| `MaxPwmRaw` | `UINT` | `65535` | Full-scale integer for target PWM port |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `PwmOut` | `UINT` | — | Raw scaled PWM output |
| `EffectivePct` | `REAL` | — | Actual commanded duty in `%` |
| `Running` | `BOOL` | — | TRUE when above deadband and enabled |
| `KickActive` | `BOOL` | — | TRUE while kick-start pulse is active |

> **Note:** Set `KickTime := T#0s` to use pure deadband-to-minimum scaling without a startup pulse.

### `FB_RampGen`

**Asymmetric rate limiter / soft-start and soft-stop ramp generator.**

- **Source:** [`pous/function-blocks/FB_RampGen.st`](../../pous/function-blocks/FB_RampGen.st)

Moves `OutVal` smoothly toward `Target` with independent upward (`MaxStepUp`) and downward (`MaxStepDown`) slew rates expressed in units per second. Great for motor soft-start, servo smoothing, and LED dimming.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Target` | `REAL` | — | Desired target value |
| `MaxStepUp` | `REAL` | `50.0` | Maximum upward change per second |
| `MaxStepDown` | `REAL` | `50.0` | Maximum downward change per second |
| `DtSec` | `REAL` | `0.05` | PLC task cycle time in seconds |
| `Reset` | `BOOL` | `FALSE` | Jumps output immediately to `ResetVal` |
| `ResetVal` | `REAL` | `0.0` | Value loaded when `Reset` is TRUE |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Rate-limited output value |
| `AtTarget` | `BOOL` | — | TRUE when `OutVal = Target` |

> **Note:** Match `DtSec` to your PLC task interval. Use `Reset` to jump immediately to `ResetVal` on startup or emergency stop.

### `FB_SimplePID`

**PID controller with derivative-on-measurement, anti-windup, and bumpless manual mode.**

- **Source:** [`pous/function-blocks/FB_SimplePID.st`](../../pous/function-blocks/FB_SimplePID.st)

Computes derivative action from `PV` rather than error to eliminate setpoint kick. Conditional integration freezes the `I` term while saturated to prevent windup. In `ManualMode`, the integrator tracks `ManualOut` for bumpless return to automatic control.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables PID; resets integrator when FALSE |
| `ManualMode` | `BOOL` | `FALSE` | TRUE forces output to `ManualOut` with bumpless tracking |
| `ManualOut` | `REAL` | `0.0` | Manual output command |
| `SP` | `REAL` | — | Target setpoint |
| `PV` | `REAL` | — | Measured process variable |
| `Kp` | `REAL` | `1.0` | Proportional gain (positive) |
| `Ki` | `REAL` | `0.1` | Integral gain (1/s; 0 disables I) |
| `Kd` | `REAL` | `0.0` | Derivative gain (s; 0 disables D) |
| `DtSec` | `REAL` | `0.05` | PLC task cycle time in seconds |
| `Deadband` | `REAL` | `0.0` | Control error deadband around SP |
| `OutMin` | `REAL` | `0.0` | Lower output clamp |
| `OutMax` | `REAL` | `100.0` | Upper output clamp |
| `Reverse` | `BOOL` | `FALSE` | FALSE = heating/direct, TRUE = cooling/reverse |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutVal` | `REAL` | — | Clamped controller output |
| `Error` | `REAL` | — | Computed control error (after deadband) |
| `Saturated` | `BOOL` | — | TRUE when output hits `OutMin` or `OutMax` |

> **Note:** Always match `DtSec` to your PLC task interval in seconds (e.g. `T#50ms` -> `0.05`). Set `Ki := 0.0` for P/PD control and `Kd := 0.0` for P/PI control.

### `FB_SlowPWM`

**Time-proportioned slow PWM output for SSRs, heaters, and relays.**

- **Source:** [`pous/function-blocks/FB_SlowPWM.st`](../../pous/function-blocks/FB_SlowPWM.st)

Converts a continuous `0..100 %` duty cycle (typically from `FB_SimplePID`) into a binary output `Q` over a configurable window `PeriodSec`. `MinPulseSec` suppresses ultra-short slivers at very low or near-100 % demand.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables PWM output; resets window when FALSE |
| `Duty` | `REAL` | `0.0` | Requested duty cycle (`0.0..100.0 %`) |
| `PeriodSec` | `REAL` | `4.0` | PWM window period in seconds (min 0.1 s) |
| `MinPulseSec` | `REAL` | `0.2` | Minimum allowed ON/OFF pulse width in seconds |
| `DtSec` | `REAL` | `0.05` | PLC task cycle time in seconds |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Digital output for SSR or relay |

> **Note:** Typical `PeriodSec`: `1.0 - 2.0 s` for zero-crossing SSRs, `10.0 - 30.0 s` for electromechanical relays.

---

## Safety & Diagnostics

### `FB_AlarmLatch`

**Industrial alarm latch with on-delay debounce and rising-edge ACK.**

- **Source:** [`pous/function-blocks/FB_AlarmLatch.st`](../../pous/function-blocks/FB_AlarmLatch.st)

Ignores fault glitches shorter than `OnDelay`, latches valid alarms, and keeps `Unacked` high until a rising edge arrives on `Ack` (preventing a stuck ACK button from silencing future alarms). Once acknowledged and cleared, the latch resets automatically.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables alarm evaluation; clears latch when FALSE |
| `FaultIn` | `BOOL` | — | Raw fault condition input |
| `OnDelay` | `TIME` | `T#500ms` | Debounce/persistence delay before latching |
| `AutoReset` | `BOOL` | `FALSE` | TRUE clears latch automatically when fault clears |
| `Ack` | `BOOL` | — | Acknowledge button (rising edge sensitive) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `AlarmActive` | `BOOL` | — | Filtered fault currently present |
| `AlarmLatched` | `BOOL` | — | Alarm active or awaiting acknowledgement |
| `Unacked` | `BOOL` | — | TRUE until acknowledged (for blinking/horn) |
| `NewAlarmPulse` | `BOOL` | — | 1-scan pulse when alarm first latches |

> **Note:** Feed `Unacked` into `FB_BlinkPattern` for a flashing lamp/buzzer, and `AlarmLatched AND NOT Unacked` for a steady fault indicator.

### `FB_CommWatchdog`

**Heartbeat communication watchdog with fail-safe latch.**

- **Source:** [`pous/function-blocks/FB_CommWatchdog.st`](../../pous/function-blocks/FB_CommWatchdog.st)

Monitors both rising and falling edges of a toggling `Heartbeat` bit from a master PLC, HMI, or SCADA server. If no edge arrives within `Timeout`, `SafeMode` latches TRUE to force heaters, valves, or motors into a safe state.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables watchdog; `SafeMode` is TRUE when disabled |
| `Heartbeat` | `BOOL` | — | Toggling alive bit from remote master/HMI |
| `Timeout` | `TIME` | `T#5s` | Max allowed silence before fault |
| `AutoRecover` | `BOOL` | `TRUE` | TRUE clears fault automatically when edges resume |
| `AckReset` | `BOOL` | `FALSE` | Manual fault reset input |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `CommOK` | `BOOL` | — | TRUE when enabled and heartbeat is healthy |
| `Fault` | `BOOL` | — | Latched timeout fault flag |
| `SafeMode` | `BOOL` | — | Fail-safe output (`Fault OR NOT Enable`) |

> **Note:** Set `AutoRecover := FALSE` in safety-sensitive processes so an operator must explicitly pulse `AckReset` after communication returns.

### `FB_RuntimeCounter`

**Drift-free operating hour counter with preload and service alert.**

- **Source:** [`pous/function-blocks/FB_RuntimeCounter.st`](../../pous/function-blocks/FB_RuntimeCounter.st)

Accumulates `DtSec` in a fractional accumulator rather than relying on a self-resetting `TON` timer (which loses one scan every second). Supports restoring previous `TotalSec` from EEPROM/FRAM or Modbus via `LoadEn`/`LoadSec`.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Run` | `BOOL` | — | TRUE while equipment is operating |
| `DtSec` | `REAL` | `0.05` | PLC task cycle time in seconds |
| `ServiceHours` | `UDINT` | `100` | Hours threshold for `ServiceDue` (0 disables) |
| `LoadEn` | `BOOL` | `FALSE` | Rising edge loads `LoadSec` into counter |
| `LoadSec` | `UDINT` | `0` | Preload value in seconds |
| `Reset` | `BOOL` | `FALSE` | Rising edge resets counters to 0 |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `TotalSec` | `UDINT` | — | Total accumulated runtime in seconds |
| `Hours` | `UDINT` | — | Whole elapsed hours |
| `Minutes` | `UINT` | — | Remainder minutes (`0..59`) |
| `Seconds` | `UINT` | — | Remainder seconds (`0..59`) |
| `ServiceDue` | `BOOL` | — | TRUE when `Hours >= ServiceHours` (> 0) |

> **Note:** Expose `TotalSec` (`UDINT`) across two 16-bit Modbus registers (`%MD`) for persistent SCADA/HMI logging.

### `FB_StallDetect`

**Actuator stall and missing-feedback protection with safe cutoff.**

- **Source:** [`pous/function-blocks/FB_StallDetect.st`](../../pous/function-blocks/FB_StallDetect.st)

Verifies that an actuator responds to `Cmd`. In level mode (`PulseMode = FALSE`) it expects a static feedback contact; in pulse mode (`PulseMode = TRUE`) it expects continuous edge transitions after `StartupIgnore`. Masks `SafeCmd` off immediately upon fault.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables supervision; clears latch when FALSE |
| `Cmd` | `BOOL` | — | Requested actuator run command |
| `Feedback` | `BOOL` | — | Aux contact, limit switch, or motion pulse input |
| `PulseMode` | `BOOL` | `FALSE` | FALSE = static level feedback, TRUE = edge toggling |
| `StartupIgnore` | `TIME` | `T#0s` | Grace period for initial motor spin-up |
| `Timeout` | `TIME` | `T#5s` | Allowed time without feedback (`T#0s` disables) |
| `AutoReset` | `BOOL` | `FALSE` | TRUE resets fault once `Cmd` turns FALSE |
| `AckReset` | `BOOL` | `FALSE` | Rising edge manual reset |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `SafeCmd` | `BOOL` | — | Gated actuator command (`FALSE` on fault) |
| `Fault` | `BOOL` | — | Latched stall/feedback fault |
| `Monitoring` | `BOOL` | — | TRUE while actively supervising motion |

> **Note:** For slow inductive or optical motion sensors, keep `Timeout` at least 2-3x longer than the maximum expected interval between pulses.

---

## Process Control & Scheduling

### `FB_FlowTotalizer`

**Dual-mode flow totalizer and batch doser (pulse or rate).**

- **Source:** [`pous/function-blocks/FB_FlowTotalizer.st`](../../pous/function-blocks/FB_FlowTotalizer.st)

Accumulates dispensed volume either from discrete pulses (`UsePulseMode = TRUE`) or by integrating an analog flow rate `RatePerMin` (`UsePulseMode = FALSE`). Offers independent batch and total resets plus a `BatchDone` cutoff flag.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables integration/counting |
| `UsePulseMode` | `BOOL` | `TRUE` | TRUE = `PulseIn` edges; FALSE = integrate `RatePerMin` |
| `PulseIn` | `BOOL` | `FALSE` | Flow meter digital pulse input |
| `UnitsPerPulse` | `REAL` | `1.0` | Volume added per rising edge |
| `RatePerMin` | `REAL` | `0.0` | Instantaneous flow rate (units/min) |
| `DtSec` | `REAL` | `0.05` | PLC task cycle time in seconds |
| `BatchTarget` | `REAL` | `0.0` | Target batch volume (0 disables `BatchDone`) |
| `ResetBatch` | `BOOL` | `FALSE` | Rising edge resets `BatchVal` only |
| `ResetTotal` | `BOOL` | `FALSE` | Rising edge resets total, batch, and pulse count |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `TotalVal` | `REAL` | — | Total accumulated volume |
| `BatchVal` | `REAL` | — | Current batch accumulated volume |
| `Remaining` | `REAL` | — | Remaining volume to `BatchTarget` |
| `BatchDone` | `BOOL` | — | TRUE when `BatchVal >= BatchTarget` (> 0) |
| `PulseCount` | `UDINT` | — | Lossless rising-edge pulse counter (`UDINT`) |

> **Note:** Pulse mode runs inside the PLC scan loop (suitable for slow meters up to a few Hz). For long-term totals where 32-bit `REAL` loses precision (>7 digits), read the lossless `UDINT` `PulseCount`.

### `FB_StepSeq`

**Step sequencer with jump support and per-step timeout watchdog.**

- **Source:** [`pous/function-blocks/FB_StepSeq.st`](../../pous/function-blocks/FB_StepSeq.st)

Clean integer state-machine engine (`0` = idle, `1..MaxStep` = active sequence) with a built-in step watchdog timer. If `NextStep` fails to arrive within `StepTimeout`, execution halts on the stuck step and raises `TimeoutFault`.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables sequencer; resets to step 0 when FALSE |
| `Reset` | `BOOL` | `FALSE` | Resets to step 0 and clears timeout fault |
| `NextStep` | `BOOL` | — | Transition trigger to next step |
| `EdgeMode` | `BOOL` | `TRUE` | TRUE = rising edge advance; FALSE = level w/ 1-scan guard |
| `MaxStep` | `INT` | `5` | Last step index before wrapping to 0 |
| `JumpEn` | `BOOL` | `FALSE` | Rising edge jumps to `JumpTarget` and clears fault |
| `JumpTarget` | `INT` | `0` | Destination step index for jump |
| `StepTimeout` | `TIME` | `T#10s` | Max dwell time per active step (`T#0s` disables) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Step` | `INT` | — | Active step index (`0..MaxStep`) |
| `StepEntered` | `BOOL` | — | 1-scan pulse whenever `Step` changes |
| `StepTimeOK` | `BOOL` | — | TRUE while active step is running without timeout |
| `TimeoutFault` | `BOOL` | — | TRUE when current step exceeded `StepTimeout` |

> **Note:** Set `EdgeMode := FALSE` when feeding continuous sensor conditions so a 1-scan guard prevents skipping multiple steps at once.

### `FB_TimeWindow`

**Daily/weekly time window scheduler supporting overnight windows.**

- **Source:** [`pous/function-blocks/FB_TimeWindow.st`](../../pous/function-blocks/FB_TimeWindow.st)

Evaluates hour/minute schedules delivered from NTP, RTC, or Modbus registers. Handles overnight intervals like `22:00..06:00` accurately including assigning the post-midnight portion to the previous weekday for `DayMask` filtering.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables scheduled output |
| `CurHour` | `UINT` | `0` | Current hour (`0..23`) |
| `CurMin` | `UINT` | `0` | Current minute (`0..59`) |
| `CurDay` | `UINT` | `1` | Current weekday (`1 = Mon .. 7 = Sun`) |
| `StartHour` | `UINT` | `6` | Window start hour (`0..23`) |
| `StartMin` | `UINT` | `0` | Window start minute (`0..59`) |
| `StopHour` | `UINT` | `22` | Window stop hour (`0..23`) |
| `StopMin` | `UINT` | `0` | Window stop minute (`0..59`) |
| `UseDayMask` | `BOOL` | `FALSE` | TRUE enables weekday filtering |
| `DayMask` | `UINT` | `127` | Weekday bitmask (bit 0 = Mon .. bit 6 = Sun) |
| `ForceOn` | `BOOL` | `FALSE` | Manual override ON |
| `ForceOff` | `BOOL` | `FALSE` | Manual override OFF (highest priority) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Q` | `BOOL` | — | Final controlled output |
| `InWindow` | `BOOL` | — | TRUE when inside schedule (ignores Enable/Force) |
| `TimeErr` | `BOOL` | — | TRUE on out-of-range hour, minute, or day input |

> **Note:** `DayMask` bits: bit 0 = Mon (1), bit 1 = Tue (2), ..., bit 6 = Sun (64). Useful values: `31` = Mon-Fri, `96` = Sat-Sun, `127` = every day. `ForceOff` has highest priority.

---

## Communications & Modbus

### `FB_Pack8`

**Packs 8 BOOL flags into a single UINT byte (0..255).**

- **Source:** [`pous/function-blocks/FB_Pack8.st`](../../pous/function-blocks/FB_Pack8.st)

Uses pure `UINT` arithmetic (no bitwise operators) for rock-solid MatIEC compatibility. Combine two instances into one 16-bit Modbus register with `Reg := Low.OutReg + (High.OutReg * 256);`.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `B0` | `BOOL` | `FALSE` | Bit 0 input (weight 1) |
| `B1` | `BOOL` | `FALSE` | Bit 1 input (weight 2) |
| `B2` | `BOOL` | `FALSE` | Bit 2 input (weight 4) |
| `B3` | `BOOL` | `FALSE` | Bit 3 input (weight 8) |
| `B4` | `BOOL` | `FALSE` | Bit 4 input (weight 16) |
| `B5` | `BOOL` | `FALSE` | Bit 5 input (weight 32) |
| `B6` | `BOOL` | `FALSE` | Bit 6 input (weight 64) |
| `B7` | `BOOL` | `FALSE` | Bit 7 input (weight 128) |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `OutReg` | `UINT` | — | Packed byte value (`0..255`) |
| `ActiveCount` | `UINT` | — | Number of TRUE inputs (`0..8`) |
| `AnyOn` | `BOOL` | — | TRUE if at least one input bit is TRUE |

> **Note:** Can also feed `DayMask` of `FB_TimeWindow` directly from 7 individual UI checkbox bits (`B0` = Mon .. `B6` = Sun).

### `FB_Unpack8`

**Unpacks the low or high byte of a UINT register into 8 BOOL outputs.**

- **Source:** [`pous/function-blocks/FB_Unpack8.st`](../../pous/function-blocks/FB_Unpack8.st)

Extracts bits `0..7` (`UseHighByte = FALSE`) or bits `8..15` (`UseHighByte = TRUE`) from a 16-bit Modbus register using portable integer division and `MOD` arithmetic.

#### Inputs (`VAR_INPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `Enable` | `BOOL` | `TRUE` | Enables unpacking |
| `InReg` | `UINT` | — | 16-bit source register (e.g. Modbus `%MW` / `%IW`) |
| `UseHighByte` | `BOOL` | `FALSE` | FALSE = bits 0..7; TRUE = bits 8..15 |
| `ClearOnDisable` | `BOOL` | `TRUE` | TRUE clears outputs when `Enable = FALSE` |

#### Outputs (`VAR_OUTPUT`)

| Name | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `B0` | `BOOL` | — | Bit 0 output |
| `B1` | `BOOL` | — | Bit 1 output |
| `B2` | `BOOL` | — | Bit 2 output |
| `B3` | `BOOL` | — | Bit 3 output |
| `B4` | `BOOL` | — | Bit 4 output |
| `B5` | `BOOL` | — | Bit 5 output |
| `B6` | `BOOL` | — | Bit 6 output |
| `B7` | `BOOL` | — | Bit 7 output |
| `ByteVal` | `UINT` | — | Extracted byte value (`0..255`) |
| `ActiveCount` | `UINT` | — | Number of TRUE outputs (`0..8`) |
| `AnyOn` | `BOOL` | — | TRUE if any output bit is TRUE |

> **Note:** Set `ClearOnDisable := FALSE` if outputs should freeze at their last valid state when `Enable` drops.

