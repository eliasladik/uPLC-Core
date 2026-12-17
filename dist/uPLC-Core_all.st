(* =============================================================================
 * uPLC-Core v1.0.0 - Combined IEC 61131-3 ST Library
 * Namespace: uplc_core
 * License  : MIT (Copyright (c) 2026 Ladislav Elias / eliasladik)
 * Blocks   : 24 Function Blocks for OpenPLC on MCU targets
 * Standard : Pure IEC 61131-3 Structured Text (STruC++ / MatIEC, ASCII only)
 * ============================================================================= *)

FUNCTION_BLOCK FB_ButtonCtrl
(* =============================================================================
 * Function Block : FB_ButtonCtrl
 * Category       : 01_io_and_ui
 * Summary        : Symmetric debounce with short-press and long-press detection.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    BtnIn         : BOOL;
    DebounceTime  : TIME := T#30ms;
    LongPressTime : TIME := T#1000ms;
END_VAR
VAR_OUTPUT
    State      : BOOL; (* Debounced current button state *)
    ShortPulse : BOOL; (* 1-scan pulse on release after short press *)
    LongPulse  : BOOL; (* 1-scan pulse when long-press threshold is reached *)
    LongActive : BOOL; (* TRUE while button remains held after long press *)
END_VAR
VAR
    T_On       : TON;
    T_Off      : TON;
    T_Long     : TON;
    R_Btn      : R_TRIG;
    F_Btn      : F_TRIG;
    R_Long     : R_TRIG;
    CleanState : BOOL;
    LongLatch  : BOOL;
END_VAR

T_On(IN := BtnIn, PT := DebounceTime);
T_Off(IN := NOT BtnIn, PT := DebounceTime);

IF T_On.Q THEN
    CleanState := TRUE;
ELSIF T_Off.Q THEN
    CleanState := FALSE;
END_IF;

R_Btn(CLK := CleanState);
F_Btn(CLK := CleanState);
T_Long(IN := CleanState, PT := LongPressTime);
R_Long(CLK := T_Long.Q);

ShortPulse := FALSE;
LongPulse  := FALSE;

IF R_Btn.Q THEN
    LongLatch := FALSE;
END_IF;

IF R_Long.Q THEN
    LongLatch := TRUE;
    LongPulse := TRUE;
END_IF;

IF F_Btn.Q AND NOT LongLatch THEN
    ShortPulse := TRUE;
END_IF;

State      := CleanState;
LongActive := LongLatch AND CleanState;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_BlinkPattern
(* =============================================================================
 * Function Block : FB_BlinkPattern
 * Category       : 01_io_and_ui
 * Summary        : Asymmetric pulse/blink generator for status LEDs, buzzers, and cycling.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable  : BOOL;
    TimeOn  : TIME := T#500ms;
    TimeOff : TIME := T#500ms;
END_VAR
VAR_OUTPUT
    Q : BOOL;
END_VAR
VAR
    OutState : BOOL;
    T_On     : TON;
    T_Off    : TON;
    R_En     : R_TRIG;
END_VAR

R_En(CLK := Enable);

IF NOT Enable THEN
    OutState := FALSE;
    T_On(IN := FALSE, PT := TimeOn);
    T_Off(IN := FALSE, PT := TimeOff);
ELSE
    IF R_En.Q THEN
        OutState := TRUE;
    END_IF;

    T_On(IN := OutState, PT := TimeOn);
    T_Off(IN := NOT OutState, PT := TimeOff);

    IF OutState AND T_On.Q THEN
        OutState := FALSE;
    ELSIF (NOT OutState) AND T_Off.Q THEN
        OutState := TRUE;
    END_IF;
END_IF;

Q := OutState;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_QuadEncoder
(* =============================================================================
 * Function Block : FB_QuadEncoder
 * Category       : 01_io_and_ui
 * Summary        : Gray-code quadrature encoder decoder for rotary UI dials (e.g. EC11).
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable    : BOOL := TRUE;
    ChA       : BOOL;
    ChB       : BOOL;
    InvertDir : BOOL := FALSE;
    Divisor   : INT := 4;      (* 4 = 1 step per EC11 detent, 1 = full 4x resolution *)
    MinPos    : INT := 0;
    MaxPos    : INT := 100;
    LoadEn    : BOOL := FALSE; (* Rising edge loads LoadPos *)
    LoadPos   : INT := 0;
    Reset     : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    Position : INT;
    StepUp   : BOOL; (* 1-scan pulse when incremented *)
    StepDown : BOOL; (* 1-scan pulse when decremented *)
    AtMin    : BOOL;
    AtMax    : BOOL;
END_VAR
VAR
    PrevState   : INT;
    CurState    : INT;
    Trans       : INT;
    Delta       : INT;
    SubCount    : INT;
    EffDiv      : INT;
    SafeMin     : INT;
    SafeMax     : INT;
    CurPos      : INT;
    R_Load      : R_TRIG;
    Initialized : BOOL;
END_VAR

IF MinPos <= MaxPos THEN
    SafeMin := MinPos;
    SafeMax := MaxPos;
ELSE
    SafeMin := MaxPos;
    SafeMax := MinPos;
END_IF;

IF Divisor < 1 THEN
    EffDiv := 1;
ELSE
    EffDiv := Divisor;
END_IF;

CurState := 0;
IF ChA THEN
    CurState := CurState + 2;
END_IF;
IF ChB THEN
    CurState := CurState + 1;
END_IF;

R_Load(CLK := LoadEn);
StepUp   := FALSE;
StepDown := FALSE;

IF Reset THEN
    CurPos      := 0;
    SubCount    := 0;
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF R_Load.Q THEN
    CurPos      := LoadPos;
    SubCount    := 0;
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF NOT Initialized THEN
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF Enable THEN
    Trans := (PrevState * 4) + CurState;

    CASE Trans OF
        1, 7, 14, 8:
            Delta := 1;
        2, 11, 13, 4:
            Delta := -1;
    ELSE
        Delta := 0;
    END_CASE;

    IF InvertDir THEN
        Delta := -Delta;
    END_IF;

    SubCount  := SubCount + Delta;
    PrevState := CurState;

    IF SubCount >= EffDiv THEN
        SubCount := SubCount - EffDiv;
        IF CurPos < SafeMax THEN
            CurPos := CurPos + 1;
            StepUp := TRUE;
        ELSE
            SubCount := 0;
        END_IF;
    ELSIF SubCount <= (-EffDiv) THEN
        SubCount := SubCount + EffDiv;
        IF CurPos > SafeMin THEN
            CurPos   := CurPos - 1;
            StepDown := TRUE;
        ELSE
            SubCount := 0;
        END_IF;
    END_IF;
ELSE
    PrevState := CurState;
END_IF;

IF CurPos < SafeMin THEN
    CurPos := SafeMin;
ELSIF CurPos > SafeMax THEN
    CurPos := SafeMax;
END_IF;

Position := CurPos;
AtMin    := (CurPos <= SafeMin);
AtMax    := (CurPos >= SafeMax);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_Median3
(* =============================================================================
 * Function Block : FB_Median3
 * Category       : 02_signal_and_sensors
 * Summary        : 3-sample median filter to reject isolated ADC or ultrasonic spikes.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    InVal : REAL;
    Reset : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    OutVal : REAL;
END_VAR
VAR
    S0          : REAL;
    S1          : REAL;
    S2          : REAL;
    Initialized : BOOL;
END_VAR

IF (NOT Initialized) OR Reset THEN
    S0          := InVal;
    S1          := InVal;
    S2          := InVal;
    Initialized := TRUE;
ELSE
    S2 := S1;
    S1 := S0;
    S0 := InVal;
END_IF;

IF (S0 >= S1) AND (S0 >= S2) THEN
    IF S1 >= S2 THEN
        OutVal := S1;
    ELSE
        OutVal := S2;
    END_IF;
ELSIF (S1 >= S0) AND (S1 >= S2) THEN
    IF S0 >= S2 THEN
        OutVal := S0;
    ELSE
        OutVal := S2;
    END_IF;
ELSE
    IF S0 >= S1 THEN
        OutVal := S0;
    ELSE
        OutVal := S1;
    END_IF;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_AnalogScaleFilter
(* =============================================================================
 * Function Block : FB_AnalogScaleFilter
 * Category       : 02_signal_and_sensors
 * Summary        : Linear analog scaling with exponential moving average (EMA) low-pass filter.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    RawVal : UINT;         (* Raw value from %IW input *)
    RawMin : REAL := 0.0;
    RawMax : REAL := 4095.0; (* e.g. 1023.0 (10-bit), 4095.0 (12-bit), 65535.0 (16-bit HAL) *)
    EngMin : REAL := 0.0;
    EngMax : REAL := 100.0;
    Alpha  : REAL := 0.2;  (* 0.05 = heavy smoothing, 1.0 = no filtering *)
    Clamp  : BOOL := TRUE; (* Clamp output to EngMin..EngMax *)
    Reset  : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    OutVal  : REAL;
    Percent : REAL;
    Error   : BOOL;
END_VAR
VAR
    RawF        : REAL;
    Norm        : REAL;
    FiltNorm    : REAL;
    EffAlpha    : REAL;
    Initialized : BOOL;
END_VAR

IF RawMax = RawMin THEN
    Error := TRUE;
ELSE
    Error := FALSE;
    RawF  := UINT_TO_REAL(RawVal);
    Norm  := (RawF - RawMin) / (RawMax - RawMin);

    IF Clamp THEN
        IF Norm < 0.0 THEN
            Norm := 0.0;
        ELSIF Norm > 1.0 THEN
            Norm := 1.0;
        END_IF;
    END_IF;

    IF Alpha < 0.0 THEN
        EffAlpha := 0.0;
    ELSIF Alpha > 1.0 THEN
        EffAlpha := 1.0;
    ELSE
        EffAlpha := Alpha;
    END_IF;

    IF (NOT Initialized) OR Reset THEN
        FiltNorm    := Norm;
        Initialized := TRUE;
    ELSE
        FiltNorm := FiltNorm + EffAlpha * (Norm - FiltNorm);
    END_IF;

    Percent := FiltNorm * 100.0;
    OutVal  := EngMin + FiltNorm * (EngMax - EngMin);
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_LinearLUT5
(* =============================================================================
 * Function Block : FB_LinearLUT5
 * Category       : 02_signal_and_sensors
 * Summary        : 5-point piecewise linear lookup table (LUT) for nonlinear sensors.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    InX   : REAL;
    X0    : REAL := 0.0;
    X1    : REAL := 1024.0;
    X2    : REAL := 2048.0;
    X3    : REAL := 3072.0;
    X4    : REAL := 4095.0;
    Y0    : REAL := 0.0;
    Y1    : REAL := 25.0;
    Y2    : REAL := 50.0;
    Y3    : REAL := 75.0;
    Y4    : REAL := 100.0;
    Clamp : BOOL := TRUE; (* TRUE = clamp to endpoints, FALSE = extrapolate *)
END_VAR
VAR_OUTPUT
    OutY       : REAL;
    OutOfRange : BOOL;
    Error      : BOOL;    (* TRUE = X0..X4 are not strictly ascending *)
END_VAR

IF NOT ((X0 < X1) AND (X1 < X2) AND (X2 < X3) AND (X3 < X4)) THEN
    Error      := TRUE;
    OutOfRange := FALSE;
    OutY       := 0.0;
ELSE
    Error      := FALSE;
    OutOfRange := (InX < X0) OR (InX > X4);

    IF InX <= X0 THEN
        IF Clamp THEN
            OutY := Y0;
        ELSE
            OutY := Y0 + ((InX - X0) / (X1 - X0)) * (Y1 - Y0);
        END_IF;
    ELSIF InX <= X1 THEN
        OutY := Y0 + ((InX - X0) / (X1 - X0)) * (Y1 - Y0);
    ELSIF InX <= X2 THEN
        OutY := Y1 + ((InX - X1) / (X2 - X1)) * (Y2 - Y1);
    ELSIF InX <= X3 THEN
        OutY := Y2 + ((InX - X2) / (X3 - X2)) * (Y3 - Y2);
    ELSIF InX <= X4 THEN
        OutY := Y3 + ((InX - X3) / (X4 - X3)) * (Y4 - Y3);
    ELSE
        IF Clamp THEN
            OutY := Y4;
        ELSE
            OutY := Y3 + ((InX - X3) / (X4 - X3)) * (Y4 - Y3);
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_SensorDiag
(* =============================================================================
 * Function Block : FB_SensorDiag
 * Category       : 02_signal_and_sensors
 * Summary        : Sensor range fault (open/short wire) and stuck-value diagnostics with fallback.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable           : BOOL := TRUE;
    Val              : REAL;
    LowFaultLim      : REAL := 10.0;
    HighFaultLim     : REAL := 4085.0;
    RangeDelay       : TIME := T#500ms;
    EnableStuckCheck : BOOL := FALSE;
    MinDelta         : REAL := 1.0;     (* Minimum delta to reset stuck timer *)
    StuckTime        : TIME := T#60s;
    SafeValue        : REAL := 0.0;
END_VAR
VAR_OUTPUT
    OutVal     : REAL;
    FaultLow   : BOOL;
    FaultHigh  : BOOL;
    FaultStuck : BOOL;
    AnyFault   : BOOL;
END_VAR
VAR
    T_Low       : TON;
    T_High      : TON;
    T_Stuck     : TON;
    RefVal      : REAL;
    Moved       : BOOL;
    Initialized : BOOL;
END_VAR

IF NOT Enable THEN
    T_Low(IN := FALSE, PT := RangeDelay);
    T_High(IN := FALSE, PT := RangeDelay);
    T_Stuck(IN := FALSE, PT := StuckTime);
    Initialized := FALSE;
    FaultLow    := FALSE;
    FaultHigh   := FALSE;
    FaultStuck  := FALSE;
    AnyFault    := FALSE;
    OutVal      := Val;
ELSE
    IF NOT Initialized THEN
        RefVal      := Val;
        Initialized := TRUE;
    END_IF;

    T_Low(IN := (Val < LowFaultLim), PT := RangeDelay);
    T_High(IN := (Val > HighFaultLim), PT := RangeDelay);

    Moved := (ABS(Val - RefVal) > ABS(MinDelta));
    IF Moved OR (NOT EnableStuckCheck) OR T_Low.Q OR T_High.Q THEN
        RefVal := Val;
    END_IF;

    T_Stuck(
        IN := EnableStuckCheck AND (NOT Moved) AND
              (NOT T_Low.Q) AND (NOT T_High.Q) AND (StuckTime > T#0s),
        PT := StuckTime
    );

    FaultLow   := T_Low.Q;
    FaultHigh  := T_High.Q;
    FaultStuck := T_Stuck.Q;
    AnyFault   := FaultLow OR FaultHigh OR FaultStuck;

    IF AnyFault THEN
        OutVal := SafeValue;
    ELSE
        OutVal := Val;
    END_IF;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_HysteresisRelay
(* =============================================================================
 * Function Block : FB_HysteresisRelay
 * Category       : 03_control_and_actuators
 * Summary        : Thermostat / on-off controller with hysteresis and anti-short-cycle timers.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable     : BOOL := TRUE;
    PV         : REAL;          (* Process variable *)
    SP         : REAL;          (* Setpoint *)
    Hyst       : REAL := 1.0;   (* Total hysteresis band width *)
    CoolMode   : BOOL := FALSE; (* FALSE = heating, TRUE = cooling *)
    MinOnTime  : TIME := T#5s;
    MinOffTime : TIME := T#5s;
END_VAR
VAR_OUTPUT
    Q : BOOL;
END_VAR
VAR
    HalfH    : REAL;
    ReqOn    : BOOL;
    ReqOff   : BOOL;
    OutState : BOOL;
    T_MinOn  : TON;
    T_MinOff : TON;
END_VAR

HalfH := ABS(Hyst) * 0.5;

T_MinOn(IN := OutState, PT := MinOnTime);
T_MinOff(IN := NOT OutState, PT := MinOffTime);

IF NOT CoolMode THEN
    ReqOn  := (PV <= (SP - HalfH));
    ReqOff := (PV >= (SP + HalfH));
ELSE
    ReqOn  := (PV >= (SP + HalfH));
    ReqOff := (PV <= (SP - HalfH));
END_IF;

IF NOT Enable THEN
    OutState := FALSE;
ELSIF (NOT OutState) AND ReqOn AND T_MinOff.Q THEN
    OutState := TRUE;
ELSIF OutState AND ReqOff AND T_MinOn.Q THEN
    OutState := FALSE;
END_IF;

Q := OutState;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_SimplePID
(* =============================================================================
 * Function Block : FB_SimplePID
 * Category       : 03_control_and_actuators
 * Summary        : PID controller with derivative-on-measurement, anti-windup, and bumpless manual mode.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable     : BOOL := TRUE;
    ManualMode : BOOL := FALSE;
    ManualOut  : REAL := 0.0;
    SP         : REAL;
    PV         : REAL;
    Kp         : REAL := 1.0;   (* Proportional gain, positive *)
    Ki         : REAL := 0.1;   (* Integral gain 1/s, 0 = disabled *)
    Kd         : REAL := 0.0;   (* Derivative gain s, 0 = disabled *)
    DtSec      : REAL := 0.05;  (* PLC task cycle time in seconds *)
    Deadband   : REAL := 0.0;   (* Error deadband around SP *)
    OutMin     : REAL := 0.0;
    OutMax     : REAL := 100.0;
    Reverse    : BOOL := FALSE; (* FALSE = heating/direct, TRUE = cooling/reverse *)
END_VAR
VAR_OUTPUT
    OutVal    : REAL;
    Error     : REAL;
    Saturated : BOOL;
END_VAR
VAR
    SafeMin     : REAL;
    SafeMax     : REAL;
    EffDt       : REAL;
    EffKp       : REAL;
    EffKi       : REAL;
    EffKd       : REAL;
    Err         : REAL;
    P_Term      : REAL;
    I_Term      : REAL;
    NextI       : REAL;
    D_Term      : REAL;
    UnsatOut    : REAL;
    ClampedOut  : REAL;
    PrevPV      : REAL;
    Initialized : BOOL;
END_VAR

IF OutMin <= OutMax THEN
    SafeMin := OutMin;
    SafeMax := OutMax;
ELSE
    SafeMin := OutMax;
    SafeMax := OutMin;
END_IF;

EffDt := ABS(DtSec);
IF EffDt < 0.0001 THEN
    EffDt := 0.0001;
END_IF;

EffKp := ABS(Kp);
EffKi := ABS(Ki);
EffKd := ABS(Kd);

IF NOT Enable THEN
    I_Term      := 0.0;
    Error       := 0.0;
    Saturated   := FALSE;
    PrevPV      := PV;
    Initialized := FALSE;

    IF 0.0 < SafeMin THEN
        OutVal := SafeMin;
    ELSIF 0.0 > SafeMax THEN
        OutVal := SafeMax;
    ELSE
        OutVal := 0.0;
    END_IF;
ELSIF ManualMode THEN
    IF ManualOut < SafeMin THEN
        ClampedOut := SafeMin;
    ELSIF ManualOut > SafeMax THEN
        ClampedOut := SafeMax;
    ELSE
        ClampedOut := ManualOut;
    END_IF;

    IF Reverse THEN
        Err := PV - SP;
    ELSE
        Err := SP - PV;
    END_IF;

    IF ABS(Err) <= ABS(Deadband) THEN
        Err := 0.0;
    END_IF;

    Error       := Err;
    OutVal      := ClampedOut;
    I_Term      := ClampedOut - (EffKp * Err);
    PrevPV      := PV;
    Initialized := TRUE;
    Saturated   := (ManualOut < SafeMin) OR (ManualOut > SafeMax);
ELSE
    IF Reverse THEN
        Err := PV - SP;
    ELSE
        Err := SP - PV;
    END_IF;

    IF ABS(Err) <= ABS(Deadband) THEN
        Err := 0.0;
    END_IF;

    IF NOT Initialized THEN
        PrevPV      := PV;
        Initialized := TRUE;
    END_IF;

    P_Term := EffKp * Err;

    IF Reverse THEN
        D_Term := EffKd * (PV - PrevPV) / EffDt;
    ELSE
        D_Term := -EffKd * (PV - PrevPV) / EffDt;
    END_IF;

    IF EffKi = 0.0 THEN
        I_Term := 0.0;
    ELSE
        NextI    := I_Term + (EffKi * Err * EffDt);
        UnsatOut := P_Term + NextI + D_Term;

        IF NOT (((UnsatOut > SafeMax) AND (Err > 0.0)) OR
                ((UnsatOut < SafeMin) AND (Err < 0.0))) THEN
            I_Term := NextI;
        END_IF;
    END_IF;

    UnsatOut := P_Term + I_Term + D_Term;

    IF UnsatOut > SafeMax THEN
        ClampedOut := SafeMax;
        Saturated  := TRUE;
    ELSIF UnsatOut < SafeMin THEN
        ClampedOut := SafeMin;
        Saturated  := TRUE;
    ELSE
        ClampedOut := UnsatOut;
        Saturated  := FALSE;
    END_IF;

    OutVal := ClampedOut;
    Error  := Err;
    PrevPV := PV;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_SlowPWM
(* =============================================================================
 * Function Block : FB_SlowPWM
 * Category       : 03_control_and_actuators
 * Summary        : Time-proportioned slow PWM output for SSRs, heaters, and relays.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable      : BOOL := TRUE;
    Duty        : REAL := 0.0;  (* Duty cycle 0.0 .. 100.0 % *)
    PeriodSec   : REAL := 4.0;  (* e.g. 1-2 s for SSR, 10 s for relay *)
    MinPulseSec : REAL := 0.2;  (* Minimum on/off pulse duration in seconds *)
    DtSec       : REAL := 0.05; (* PLC task cycle time in seconds *)
END_VAR
VAR_OUTPUT
    Q : BOOL;
END_VAR
VAR
    EffPeriod : REAL;
    EffMin    : REAL;
    EffDt     : REAL;
    EffDuty   : REAL;
    OnTime    : REAL;
    Elapsed   : REAL;
END_VAR

IF NOT Enable THEN
    Q       := FALSE;
    Elapsed := 0.0;
ELSE
    EffPeriod := ABS(PeriodSec);
    IF EffPeriod < 0.1 THEN
        EffPeriod := 0.1;
    END_IF;

    EffDt  := ABS(DtSec);
    EffMin := ABS(MinPulseSec);
    IF EffMin > (EffPeriod * 0.5) THEN
        EffMin := EffPeriod * 0.5;
    END_IF;

    IF Duty < 0.0 THEN
        EffDuty := 0.0;
    ELSIF Duty > 100.0 THEN
        EffDuty := 100.0;
    ELSE
        EffDuty := Duty;
    END_IF;

    OnTime := (EffDuty / 100.0) * EffPeriod;

    IF OnTime < EffMin THEN
        OnTime := 0.0;
    ELSIF (EffPeriod - OnTime) < EffMin THEN
        OnTime := EffPeriod;
    END_IF;

    Q := (Elapsed < OnTime) AND (OnTime > 0.0);

    Elapsed := Elapsed + EffDt;
    IF Elapsed >= EffPeriod THEN
        Elapsed := Elapsed - EffPeriod;
        IF Elapsed >= EffPeriod THEN
            Elapsed := 0.0;
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_RampGen
(* =============================================================================
 * Function Block : FB_RampGen
 * Category       : 03_control_and_actuators
 * Summary        : Asymmetric rate limiter / soft-start and soft-stop ramp generator.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Target      : REAL;
    MaxStepUp   : REAL := 50.0; (* Maximum upward change per second *)
    MaxStepDown : REAL := 50.0; (* Maximum downward change per second *)
    DtSec       : REAL := 0.05; (* PLC task cycle time in seconds *)
    Reset       : BOOL := FALSE;
    ResetVal    : REAL := 0.0;
END_VAR
VAR_OUTPUT
    OutVal   : REAL;
    AtTarget : BOOL;
END_VAR
VAR
    Current  : REAL;
    StepUp   : REAL;
    StepDown : REAL;
END_VAR

StepUp   := ABS(MaxStepUp) * ABS(DtSec);
StepDown := ABS(MaxStepDown) * ABS(DtSec);

IF Reset THEN
    Current := ResetVal;
ELSIF Current < Target THEN
    Current := Current + StepUp;
    IF Current > Target THEN
        Current := Target;
    END_IF;
ELSIF Current > Target THEN
    Current := Current - StepDown;
    IF Current < Target THEN
        Current := Target;
    END_IF;
END_IF;

OutVal   := Current;
AtTarget := (Current = Target);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_MotorHBridge
(* =============================================================================
 * Function Block : FB_MotorHBridge
 * Category       : 03_control_and_actuators
 * Summary        : Safe DC motor H-bridge driver with direction dead-time, limits, and interlock.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable      : BOOL := TRUE;
    CmdFwd      : BOOL;
    CmdRev      : BOOL;
    LimitFwd    : BOOL := FALSE;     (* TRUE = forward limit switch active *)
    LimitRev    : BOOL := FALSE;     (* TRUE = reverse limit switch active *)
    SpeedPct    : REAL := 100.0;     (* Speed setpoint 0.0 .. 100.0 % *)
    MaxPwmRaw   : UINT := 65535;     (* 255 / 1023 / 65535 depending on target *)
    DeadTime    : TIME := T#200ms;   (* Pause before reversing direction *)
    BrakeOnStop : BOOL := FALSE;     (* Use only with integrated H-bridge ICs *)
END_VAR
VAR_OUTPUT
    OutFwd      : BOOL; (* IN1 pin *)
    OutRev      : BOOL; (* IN2 pin *)
    PwmOut      : UINT; (* %QW PWM output *)
    Direction   : INT;  (* 0 = stop, 1 = forward, -1 = reverse *)
    Switching   : BOOL; (* Dead-time transition active *)
    ConflictErr : BOOL; (* Both CmdFwd and CmdRev asserted *)
END_VAR
VAR
    TargetDir     : INT;
    CurDir        : INT;
    LastActiveDir : INT;
    T_Idle        : TON;
    EffSpeed      : REAL;
    IsSwitching   : BOOL;
END_VAR

T_Idle(IN := (CurDir = 0), PT := DeadTime);

ConflictErr := CmdFwd AND CmdRev;
IsSwitching := FALSE;

IF (NOT Enable) OR ConflictErr THEN
    TargetDir := 0;
ELSIF CmdFwd AND (NOT LimitFwd) THEN
    TargetDir := 1;
ELSIF CmdRev AND (NOT LimitRev) THEN
    TargetDir := -1;
ELSE
    TargetDir := 0;
END_IF;

IF TargetDir = 0 THEN
    CurDir := 0;
ELSIF CurDir = TargetDir THEN
    CurDir := TargetDir;
ELSIF CurDir <> 0 THEN
    CurDir      := 0;
    IsSwitching := TRUE;
ELSE
    IF (LastActiveDir = 0) OR (TargetDir = LastActiveDir) OR T_Idle.Q THEN
        CurDir        := TargetDir;
        LastActiveDir := TargetDir;
    ELSE
        IsSwitching := TRUE;
    END_IF;
END_IF;

IF SpeedPct < 0.0 THEN
    EffSpeed := 0.0;
ELSIF SpeedPct > 100.0 THEN
    EffSpeed := 100.0;
ELSE
    EffSpeed := SpeedPct;
END_IF;

IF CurDir = 1 THEN
    OutFwd := TRUE;
    OutRev := FALSE;
    PwmOut := REAL_TO_UINT((EffSpeed / 100.0) * UINT_TO_REAL(MaxPwmRaw));
ELSIF CurDir = -1 THEN
    OutFwd := FALSE;
    OutRev := TRUE;
    PwmOut := REAL_TO_UINT((EffSpeed / 100.0) * UINT_TO_REAL(MaxPwmRaw));
ELSIF BrakeOnStop AND Enable AND (NOT ConflictErr) AND (NOT IsSwitching) THEN
    OutFwd := TRUE;
    OutRev := TRUE;
    PwmOut := MaxPwmRaw;
ELSE
    OutFwd := FALSE;
    OutRev := FALSE;
    PwmOut := 0;
END_IF;

Direction := CurDir;
Switching := IsSwitching;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_MotorPwmBoost
(* =============================================================================
 * Function Block : FB_MotorPwmBoost
 * Category       : 03_control_and_actuators
 * Summary        : PWM scaler with deadband compensation and startup kick-start pulse.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable      : BOOL := TRUE;
    SpeedPct    : REAL := 0.0;      (* Speed request 0.0 .. 100.0 % *)
    DeadbandPct : REAL := 1.0;      (* Below this threshold output is zero *)
    MinRunPct   : REAL := 30.0;     (* Minimum active PWM above deadband *)
    KickPct     : REAL := 100.0;    (* Kick-start pulse amplitude in % *)
    KickTime    : TIME := T#250ms;  (* T#0s disables kick-start *)
    MaxPwmRaw   : UINT := 65535;    (* 255 / 1023 / 65535 depending on target *)
END_VAR
VAR_OUTPUT
    PwmOut       : UINT;
    EffectivePct : REAL;
    Running      : BOOL;
    KickActive   : BOOL;
END_VAR
VAR
    EffSpeed  : REAL;
    EffDead   : REAL;
    EffMin    : REAL;
    EffKick   : REAL;
    Norm      : REAL;
    ScaledPct : REAL;
    OutPct    : REAL;
    ReqRun    : BOOL;
    Kicking   : BOOL;
    R_Run     : R_TRIG;
    T_Kick    : TON;
END_VAR

IF SpeedPct < 0.0 THEN
    EffSpeed := 0.0;
ELSIF SpeedPct > 100.0 THEN
    EffSpeed := 100.0;
ELSE
    EffSpeed := SpeedPct;
END_IF;

IF DeadbandPct < 0.0 THEN
    EffDead := 0.0;
ELSIF DeadbandPct > 99.0 THEN
    EffDead := 99.0;
ELSE
    EffDead := DeadbandPct;
END_IF;

IF MinRunPct < 0.0 THEN
    EffMin := 0.0;
ELSIF MinRunPct > 100.0 THEN
    EffMin := 100.0;
ELSE
    EffMin := MinRunPct;
END_IF;

IF KickPct < 0.0 THEN
    EffKick := 0.0;
ELSIF KickPct > 100.0 THEN
    EffKick := 100.0;
ELSE
    EffKick := KickPct;
END_IF;

ReqRun := Enable AND (EffSpeed > EffDead);
R_Run(CLK := ReqRun);

IF NOT ReqRun THEN
    Kicking := FALSE;
ELSIF R_Run.Q AND (KickTime > T#0s) THEN
    Kicking := TRUE;
END_IF;

T_Kick(IN := Kicking, PT := KickTime);

IF T_Kick.Q THEN
    Kicking := FALSE;
END_IF;

IF NOT ReqRun THEN
    OutPct := 0.0;
ELSIF Kicking THEN
    OutPct := EffKick;
ELSE
    Norm      := (EffSpeed - EffDead) / (100.0 - EffDead);
    ScaledPct := EffMin + Norm * (100.0 - EffMin);

    IF ScaledPct < 0.0 THEN
        OutPct := 0.0;
    ELSIF ScaledPct > 100.0 THEN
        OutPct := 100.0;
    ELSE
        OutPct := ScaledPct;
    END_IF;
END_IF;

EffectivePct := OutPct;
Running      := ReqRun;
KickActive   := Kicking;
PwmOut       := REAL_TO_UINT((OutPct / 100.0) * UINT_TO_REAL(MaxPwmRaw));

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_AnalogToServo
(* =============================================================================
 * Function Block : FB_AnalogToServo
 * Category       : 03_control_and_actuators
 * Summary        : Angle-to-PWM duty converter for standard RC hobby servos (default 50 Hz).
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable       : BOOL := TRUE;
    AngleDeg     : REAL := 90.0;
    HomeDeg      : REAL := 90.0;
    OffOnDisable : BOOL := TRUE;
    MinDeg       : REAL := 0.0;
    MaxDeg       : REAL := 180.0;
    MinPulseMs   : REAL := 0.5;   (* Pulse width at MinDeg, typically 0.5-1.0 ms *)
    MaxPulseMs   : REAL := 2.5;   (* Pulse width at MaxDeg, typically 2.0-2.5 ms *)
    PwmFreqHz    : REAL := 50.0;  (* Standard RC servo requires 50 Hz *)
    PwmMaxRaw    : UINT := 65535; (* 255 / 1023 / 65535 depending on target *)
    Invert       : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    PwmOut  : UINT;
    Clamped : BOOL;
    Error   : BOOL;
END_VAR
VAR
    PeriodMs    : REAL;
    EffMaxPulse : REAL;
    TargetDeg   : REAL;
    EffAngle    : REAL;
    Norm        : REAL;
    PulseMs     : REAL;
    Duty        : REAL;
END_VAR

IF (PwmFreqHz <= 0.0) OR (MaxDeg <= MinDeg) OR
   (MinPulseMs < 0.0) OR (MaxPulseMs <= MinPulseMs) THEN
    Error   := TRUE;
    Clamped := FALSE;
    PwmOut  := 0;
ELSE
    PeriodMs := 1000.0 / PwmFreqHz;
    IF MinPulseMs >= PeriodMs THEN
        Error   := TRUE;
        Clamped := FALSE;
        PwmOut  := 0;
    ELSE
        Error := FALSE;

        IF (NOT Enable) AND OffOnDisable THEN
            Clamped := FALSE;
            PwmOut  := 0;
        ELSE
            IF Enable THEN
                TargetDeg := AngleDeg;
            ELSE
                TargetDeg := HomeDeg;
            END_IF;

            IF TargetDeg < MinDeg THEN
                EffAngle := MinDeg;
                Clamped  := TRUE;
            ELSIF TargetDeg > MaxDeg THEN
                EffAngle := MaxDeg;
                Clamped  := TRUE;
            ELSE
                EffAngle := TargetDeg;
                Clamped  := FALSE;
            END_IF;

            EffMaxPulse := MaxPulseMs;
            IF EffMaxPulse > PeriodMs THEN
                EffMaxPulse := PeriodMs;
            END_IF;

            Norm := (EffAngle - MinDeg) / (MaxDeg - MinDeg);
            IF Invert THEN
                Norm := 1.0 - Norm;
            END_IF;

            PulseMs := MinPulseMs + Norm * (EffMaxPulse - MinPulseMs);
            Duty    := PulseMs / PeriodMs;

            IF Duty < 0.0 THEN
                Duty := 0.0;
            ELSIF Duty > 1.0 THEN
                Duty := 1.0;
            END_IF;

            PwmOut := REAL_TO_UINT(Duty * UINT_TO_REAL(PwmMaxRaw));
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_LeadLag2
(* =============================================================================
 * Function Block : FB_LeadLag2
 * Category       : 03_control_and_actuators
 * Summary        : Dual-unit lead/lag alternation, boost staging, and automatic failover.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable    : BOOL := TRUE;
    CmdRun    : BOOL;
    BoostReq  : BOOL := FALSE; (* TRUE = run both healthy units *)
    Fault1    : BOOL := FALSE;
    Fault2    : BOOL := FALSE;
    AutoSwap  : BOOL := TRUE;  (* Alternate lead unit on each new start *)
    SwapPulse : BOOL := FALSE; (* Rising edge swaps lead unit manually *)
END_VAR
VAR_OUTPUT
    Run1      : BOOL;
    Run2      : BOOL;
    LeadUnit  : INT;  (* 1 or 2 *)
    BothFault : BOOL;
END_VAR
VAR
    CurLead      : INT;
    Out1         : BOOL;
    Out2         : BOOL;
    FirstRunDone : BOOL;
    R_Cmd        : R_TRIG;
    R_Swap       : R_TRIG;
END_VAR

IF (CurLead <> 1) AND (CurLead <> 2) THEN
    CurLead := 1;
END_IF;

R_Cmd(CLK := CmdRun);
R_Swap(CLK := SwapPulse);

IF R_Swap.Q THEN
    IF CurLead = 1 THEN
        CurLead := 2;
    ELSE
        CurLead := 1;
    END_IF;
ELSIF R_Cmd.Q AND AutoSwap AND FirstRunDone THEN
    IF CurLead = 1 THEN
        CurLead := 2;
    ELSE
        CurLead := 1;
    END_IF;
END_IF;

IF R_Cmd.Q THEN
    FirstRunDone := TRUE;
END_IF;

IF (CurLead = 1) AND Fault1 AND (NOT Fault2) THEN
    CurLead := 2;
ELSIF (CurLead = 2) AND Fault2 AND (NOT Fault1) THEN
    CurLead := 1;
END_IF;

BothFault := Fault1 AND Fault2;
Out1      := FALSE;
Out2      := FALSE;

IF Enable AND CmdRun AND (NOT BothFault) THEN
    IF CurLead = 1 THEN
        Out1 := NOT Fault1;
        IF BoostReq OR Fault1 THEN
            Out2 := NOT Fault2;
        END_IF;
    ELSE
        Out2 := NOT Fault2;
        IF BoostReq OR Fault2 THEN
            Out1 := NOT Fault1;
        END_IF;
    END_IF;
END_IF;

Run1     := Out1;
Run2     := Out2;
LeadUnit := CurLead;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_CommWatchdog
(* =============================================================================
 * Function Block : FB_CommWatchdog
 * Category       : 04_safety_and_diagnostics
 * Summary        : Heartbeat communication watchdog with fail-safe latch and optional auto-recover.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable      : BOOL := TRUE;
    Heartbeat   : BOOL;
    Timeout     : TIME := T#5s;
    AutoRecover : BOOL := TRUE;  (* FALSE = requires AckReset pulse *)
    AckReset    : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    CommOK   : BOOL;
    Fault    : BOOL;
    SafeMode : BOOL;
END_VAR
VAR
    R_Hb       : R_TRIG;
    F_Hb       : F_TRIG;
    Alive      : BOOL;
    FaultLatch : BOOL;
    T_Timeout  : TON;
END_VAR

R_Hb(CLK := Heartbeat);
F_Hb(CLK := Heartbeat);
Alive := R_Hb.Q OR F_Hb.Q;

T_Timeout(IN := Enable AND (NOT Alive), PT := Timeout);

IF NOT Enable THEN
    FaultLatch := FALSE;
ELSIF T_Timeout.Q THEN
    FaultLatch := TRUE;
ELSIF AckReset OR (AutoRecover AND Alive) THEN
    FaultLatch := FALSE;
END_IF;

Fault    := FaultLatch;
SafeMode := FaultLatch OR (NOT Enable);
CommOK   := Enable AND (NOT FaultLatch);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_AlarmLatch
(* =============================================================================
 * Function Block : FB_AlarmLatch
 * Category       : 04_safety_and_diagnostics
 * Summary        : Industrial alarm latch with on-delay debounce and rising-edge acknowledge.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable    : BOOL := TRUE;
    FaultIn   : BOOL;
    OnDelay   : TIME := T#500ms; (* Glitch filter delay *)
    AutoReset : BOOL := FALSE;   (* TRUE = clears without Ack once fault ends *)
    Ack       : BOOL;            (* Acknowledge input - rising edge *)
END_VAR
VAR_OUTPUT
    AlarmActive   : BOOL; (* Fault currently present *)
    AlarmLatched  : BOOL; (* Alarm active or awaiting Ack *)
    Unacked       : BOOL; (* Unacknowledged alarm flag for buzzer/blink *)
    NewAlarmPulse : BOOL; (* 1-scan pulse when new alarm triggers *)
END_VAR
VAR
    T_Delay : TON;
    R_Alarm : R_TRIG;
    R_Ack   : R_TRIG;
    Latched : BOOL;
    Acked   : BOOL;
END_VAR

T_Delay(IN := Enable AND FaultIn, PT := OnDelay);
R_Alarm(CLK := T_Delay.Q);
R_Ack(CLK := Ack);

NewAlarmPulse := FALSE;

IF NOT Enable THEN
    Latched := FALSE;
    Acked   := FALSE;
ELSE
    IF R_Alarm.Q THEN
        Latched       := TRUE;
        Acked         := FALSE;
        NewAlarmPulse := TRUE;
    END_IF;

    IF R_Ack.Q THEN
        Acked := TRUE;
    END_IF;

    IF (NOT T_Delay.Q) AND (Acked OR AutoReset) THEN
        Latched := FALSE;
        Acked   := FALSE;
    END_IF;
END_IF;

AlarmActive  := T_Delay.Q;
AlarmLatched := Latched;
Unacked      := Latched AND (NOT Acked);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_StallDetect
(* =============================================================================
 * Function Block : FB_StallDetect
 * Category       : 04_safety_and_diagnostics
 * Summary        : Actuator stall and missing-feedback protection with safe command cutoff.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable        : BOOL := TRUE;
    Cmd           : BOOL;
    Feedback      : BOOL;          (* Limit/aux contact or motion pulse sensor *)
    PulseMode     : BOOL := FALSE; (* FALSE = level feedback, TRUE = edge toggling *)
    StartupIgnore : TIME := T#0s;  (* Grace period for motor spin-up *)
    Timeout       : TIME := T#5s;  (* T#0s disables timeout fault *)
    AutoReset     : BOOL := FALSE; (* TRUE = clears fault when Cmd drops *)
    AckReset      : BOOL := FALSE; (* Rising edge manual reset *)
END_VAR
VAR_OUTPUT
    SafeCmd    : BOOL; (* Command masked off when faulted *)
    Fault      : BOOL;
    Monitoring : BOOL;
END_VAR
VAR
    R_Fb       : R_TRIG;
    F_Fb       : F_TRIG;
    R_Ack      : R_TRIG;
    T_Start    : TON;
    T_Fault    : TON;
    Moved      : BOOL;
    FaultLatch : BOOL;
END_VAR

R_Fb(CLK := Feedback);
F_Fb(CLK := Feedback);
R_Ack(CLK := AckReset);
Moved := R_Fb.Q OR F_Fb.Q;

T_Start(IN := Enable AND Cmd, PT := StartupIgnore);

T_Fault(
    IN := Enable AND Cmd AND T_Start.Q AND (NOT FaultLatch) AND
          (Timeout > T#0s) AND
          (((NOT PulseMode) AND (NOT Feedback)) OR
           (PulseMode AND (NOT Moved))),
    PT := Timeout
);

IF NOT Enable THEN
    FaultLatch := FALSE;
ELSIF T_Fault.Q THEN
    FaultLatch := TRUE;
ELSIF R_Ack.Q OR (AutoReset AND (NOT Cmd)) THEN
    FaultLatch := FALSE;
END_IF;

Fault      := FaultLatch;
SafeCmd    := Enable AND Cmd AND (NOT FaultLatch);
Monitoring := Enable AND Cmd AND T_Start.Q AND (NOT FaultLatch);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_RuntimeCounter
(* =============================================================================
 * Function Block : FB_RuntimeCounter
 * Category       : 04_safety_and_diagnostics
 * Summary        : Drift-free operating hour counter with preload support and service alert.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Run          : BOOL;
    DtSec        : REAL := 0.05;  (* PLC task cycle time in seconds *)
    ServiceHours : UDINT := 100;  (* 0 = service alert disabled *)
    LoadEn       : BOOL := FALSE; (* Rising edge loads LoadSec *)
    LoadSec      : UDINT := 0;
    Reset        : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    TotalSec   : UDINT;
    Hours      : UDINT;
    Minutes    : UINT;
    Seconds    : UINT;
    ServiceDue : BOOL;
END_VAR
VAR
    R_Load   : R_TRIG;
    R_Reset  : R_TRIG;
    SecTotal : UDINT;
    AccSec   : REAL;
    EffDt    : REAL;
END_VAR

R_Load(CLK := LoadEn);
R_Reset(CLK := Reset);

IF R_Reset.Q THEN
    SecTotal := 0;
    AccSec   := 0.0;
ELSIF R_Load.Q THEN
    SecTotal := LoadSec;
    AccSec   := 0.0;
ELSIF Run THEN
    EffDt := ABS(DtSec);
    IF EffDt > 1.0 THEN
        EffDt := 1.0;
    END_IF;

    AccSec := AccSec + EffDt;
    IF AccSec >= 1.0 THEN
        AccSec   := AccSec - 1.0;
        SecTotal := SecTotal + 1;
    END_IF;
END_IF;

TotalSec   := SecTotal;
Hours      := SecTotal / 3600;
Minutes    := UDINT_TO_UINT((SecTotal MOD 3600) / 60);
Seconds    := UDINT_TO_UINT(SecTotal MOD 60);
ServiceDue := (ServiceHours > 0) AND (Hours >= ServiceHours);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_StepSeq
(* =============================================================================
 * Function Block : FB_StepSeq
 * Category       : 05_process_and_scheduling
 * Summary        : Step sequencer with jump support and per-step timeout watchdog.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable      : BOOL := TRUE;
    Reset       : BOOL := FALSE;
    NextStep    : BOOL;          (* Advance condition *)
    EdgeMode    : BOOL := TRUE;  (* TRUE = rising edge, FALSE = level w/ 1-scan guard *)
    MaxStep     : INT := 5;      (* Last step before wrapping back to 0 *)
    JumpEn      : BOOL := FALSE; (* Rising edge jumps to JumpTarget *)
    JumpTarget  : INT := 0;
    StepTimeout : TIME := T#10s; (* T#0s disables step timeout *)
END_VAR
VAR_OUTPUT
    Step         : INT;
    StepEntered  : BOOL; (* 1-scan pulse when Step changes *)
    StepTimeOK   : BOOL;
    TimeoutFault : BOOL;
END_VAR
VAR
    R_Next      : R_TRIG;
    R_Jump      : R_TRIG;
    T_Step      : TON;
    CurStep     : INT;
    PrevStep    : INT;
    Changed     : BOOL;
    LastEntered : BOOL;
    Fault       : BOOL;
END_VAR

R_Next(CLK := NextStep);
R_Jump(CLK := JumpEn);
PrevStep := CurStep;

IF (NOT Enable) OR Reset THEN
    CurStep := 0;
    Fault   := FALSE;
ELSIF R_Jump.Q THEN
    IF JumpTarget < 0 THEN
        CurStep := 0;
    ELSIF JumpTarget > MaxStep THEN
        CurStep := MaxStep;
    ELSE
        CurStep := JumpTarget;
    END_IF;
    Fault := FALSE;
ELSIF NOT Fault THEN
    IF (EdgeMode AND R_Next.Q) OR
       ((NOT EdgeMode) AND NextStep AND (NOT LastEntered)) THEN
        IF CurStep < MaxStep THEN
            CurStep := CurStep + 1;
        ELSE
            CurStep := 0;
        END_IF;
    END_IF;
END_IF;

Changed     := (CurStep <> PrevStep);
LastEntered := Changed;

T_Step(
    IN := Enable AND (CurStep <> 0) AND (NOT Changed) AND
          (NOT Fault) AND (StepTimeout > T#0s),
    PT := StepTimeout
);

IF T_Step.Q THEN
    Fault := TRUE;
END_IF;

Step         := CurStep;
StepEntered  := Changed;
TimeoutFault := Fault;
StepTimeOK   := Enable AND (CurStep <> 0) AND (NOT Fault);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_FlowTotalizer
(* =============================================================================
 * Function Block : FB_FlowTotalizer
 * Category       : 05_process_and_scheduling
 * Summary        : Dual-mode flow totalizer and batch doser (pulse input or flow rate).
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable        : BOOL := TRUE;
    UsePulseMode  : BOOL := TRUE;    (* TRUE = PulseIn edges, FALSE = RatePerMin *)
    PulseIn       : BOOL := FALSE;
    UnitsPerPulse : REAL := 1.0;     (* e.g. liters per pulse *)
    RatePerMin    : REAL := 0.0;     (* Flow rate in units per minute *)
    DtSec         : REAL := 0.05;    (* PLC task cycle time in seconds *)
    BatchTarget   : REAL := 0.0;     (* Target batch size, 0.0 = disabled *)
    ResetBatch    : BOOL := FALSE;   (* Rising edge clears BatchVal only *)
    ResetTotal    : BOOL := FALSE;   (* Rising edge clears all totals *)
END_VAR
VAR_OUTPUT
    TotalVal   : REAL;
    BatchVal   : REAL;
    Remaining  : REAL;
    BatchDone  : BOOL;
    PulseCount : UDINT;
END_VAR
VAR
    R_Pulse      : R_TRIG;
    R_ResetBatch : R_TRIG;
    R_ResetTotal : R_TRIG;
    Tot          : REAL;
    Bat          : REAL;
    Pulses       : UDINT;
    Delta        : REAL;
END_VAR

R_Pulse(CLK := PulseIn);
R_ResetBatch(CLK := ResetBatch);
R_ResetTotal(CLK := ResetTotal);

IF R_ResetTotal.Q THEN
    Tot    := 0.0;
    Bat    := 0.0;
    Pulses := 0;
ELSIF R_ResetBatch.Q THEN
    Bat := 0.0;
ELSIF Enable THEN
    Delta := 0.0;

    IF UsePulseMode THEN
        IF R_Pulse.Q THEN
            Delta  := ABS(UnitsPerPulse);
            Pulses := Pulses + 1;
        END_IF;
    ELSE
        IF RatePerMin > 0.0 THEN
            Delta := RatePerMin * (ABS(DtSec) / 60.0);
        END_IF;
    END_IF;

    Tot := Tot + Delta;
    Bat := Bat + Delta;
END_IF;

TotalVal   := Tot;
BatchVal   := Bat;
PulseCount := Pulses;

IF BatchTarget > 0.0 THEN
    IF Bat >= BatchTarget THEN
        BatchDone := TRUE;
        Remaining := 0.0;
    ELSE
        BatchDone := FALSE;
        Remaining := BatchTarget - Bat;
    END_IF;
ELSE
    BatchDone := FALSE;
    Remaining := 0.0;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_TimeWindow
(* =============================================================================
 * Function Block : FB_TimeWindow
 * Category       : 05_process_and_scheduling
 * Summary        : Daily and weekly scheduler supporting overnight windows and day bitmasks.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable     : BOOL := TRUE;
    CurHour    : UINT := 0;     (* 0..23 *)
    CurMin     : UINT := 0;     (* 0..59 *)
    CurDay     : UINT := 1;     (* 1 = Mon .. 7 = Sun *)
    StartHour  : UINT := 6;
    StartMin   : UINT := 0;
    StopHour   : UINT := 22;
    StopMin    : UINT := 0;
    UseDayMask : BOOL := FALSE;
    DayMask    : UINT := 127;   (* Bit 0 = Mon .. Bit 6 = Sun, e.g. 31 = Mon-Fri *)
    ForceOn    : BOOL := FALSE;
    ForceOff   : BOOL := FALSE; (* Highest priority override *)
END_VAR
VAR_OUTPUT
    Q        : BOOL;
    InWindow : BOOL;
    TimeErr  : BOOL;
END_VAR
VAR
    CurTotal   : UINT;
    StartTotal : UINT;
    StopTotal  : UINT;
    CheckDay   : UINT;
    DayDiv     : UINT;
    TimeMatch  : BOOL;
    DayMatch   : BOOL;
END_VAR

TimeErr := (CurHour > 23) OR (CurMin > 59) OR
           (StartHour > 23) OR (StartMin > 59) OR
           (StopHour > 23) OR (StopMin > 59) OR
           (UseDayMask AND ((CurDay < 1) OR (CurDay > 7)));

IF TimeErr THEN
    InWindow := FALSE;
ELSE
    CurTotal   := (CurHour * 60) + CurMin;
    StartTotal := (StartHour * 60) + StartMin;
    StopTotal  := (StopHour * 60) + StopMin;
    CheckDay   := CurDay;

    IF StartTotal = StopTotal THEN
        TimeMatch := FALSE;
    ELSIF StartTotal < StopTotal THEN
        TimeMatch := (CurTotal >= StartTotal) AND (CurTotal < StopTotal);
    ELSE
        IF CurTotal >= StartTotal THEN
            TimeMatch := TRUE;
            CheckDay  := CurDay;
        ELSIF CurTotal < StopTotal THEN
            TimeMatch := TRUE;
            IF CurDay = 1 THEN
                CheckDay := 7;
            ELSE
                CheckDay := CurDay - 1;
            END_IF;
        ELSE
            TimeMatch := FALSE;
        END_IF;
    END_IF;

    IF NOT UseDayMask THEN
        DayMatch := TRUE;
    ELSE
        CASE CheckDay OF
            1: DayDiv := 1;
            2: DayDiv := 2;
            3: DayDiv := 4;
            4: DayDiv := 8;
            5: DayDiv := 16;
            6: DayDiv := 32;
            7: DayDiv := 64;
        ELSE
            DayDiv := 0;
        END_CASE;

        IF DayDiv > 0 THEN
            DayMatch := ((DayMask / DayDiv) MOD 2) <> 0;
        ELSE
            DayMatch := FALSE;
        END_IF;
    END_IF;

    InWindow := TimeMatch AND DayMatch;
END_IF;

IF (NOT Enable) OR ForceOff THEN
    Q := FALSE;
ELSIF ForceOn THEN
    Q := TRUE;
ELSE
    Q := InWindow;
END_IF;

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_Pack8
(* =============================================================================
 * Function Block : FB_Pack8
 * Category       : 06_comms_and_modbus
 * Summary        : Packs 8 BOOL flags into a single UINT byte value (0..255) for Modbus registers.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    B0 : BOOL := FALSE;
    B1 : BOOL := FALSE;
    B2 : BOOL := FALSE;
    B3 : BOOL := FALSE;
    B4 : BOOL := FALSE;
    B5 : BOOL := FALSE;
    B6 : BOOL := FALSE;
    B7 : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    OutReg      : UINT; (* 0..255 value for Modbus %MW / %QW *)
    ActiveCount : UINT; (* Number of TRUE inputs (0..8) *)
    AnyOn       : BOOL;
END_VAR
VAR
    Val : UINT;
    Cnt : UINT;
END_VAR

Val := 0;
Cnt := 0;

IF B0 THEN
    Val := Val + 1;
    Cnt := Cnt + 1;
END_IF;
IF B1 THEN
    Val := Val + 2;
    Cnt := Cnt + 1;
END_IF;
IF B2 THEN
    Val := Val + 4;
    Cnt := Cnt + 1;
END_IF;
IF B3 THEN
    Val := Val + 8;
    Cnt := Cnt + 1;
END_IF;
IF B4 THEN
    Val := Val + 16;
    Cnt := Cnt + 1;
END_IF;
IF B5 THEN
    Val := Val + 32;
    Cnt := Cnt + 1;
END_IF;
IF B6 THEN
    Val := Val + 64;
    Cnt := Cnt + 1;
END_IF;
IF B7 THEN
    Val := Val + 128;
    Cnt := Cnt + 1;
END_IF;

OutReg      := Val;
ActiveCount := Cnt;
AnyOn       := (Cnt > 0);

END_FUNCTION_BLOCK

FUNCTION_BLOCK FB_Unpack8
(* =============================================================================
 * Function Block : FB_Unpack8
 * Category       : 06_comms_and_modbus
 * Summary        : Unpacks the low or high byte of a 16-bit UINT register into 8 BOOL outputs.
 * Library        : uPLC-Core v1.0.0
 * License        : MIT
 * ============================================================================= *)

VAR_INPUT
    Enable         : BOOL := TRUE;
    InReg          : UINT;
    UseHighByte    : BOOL := FALSE; (* FALSE = bits 0..7, TRUE = bits 8..15 *)
    ClearOnDisable : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    B0          : BOOL;
    B1          : BOOL;
    B2          : BOOL;
    B3          : BOOL;
    B4          : BOOL;
    B5          : BOOL;
    B6          : BOOL;
    B7          : BOOL;
    ByteVal     : UINT; (* Extracted byte value 0..255 *)
    ActiveCount : UINT;
    AnyOn       : BOOL;
END_VAR
VAR
    Work : UINT;
    Cnt  : UINT;
END_VAR

IF Enable THEN
    IF UseHighByte THEN
        Work := (InReg / 256) MOD 256;
    ELSE
        Work := InReg MOD 256;
    END_IF;

    ByteVal := Work;
    Cnt     := 0;

    B0 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B0 THEN Cnt := Cnt + 1; END_IF;

    B1 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B1 THEN Cnt := Cnt + 1; END_IF;

    B2 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B2 THEN Cnt := Cnt + 1; END_IF;

    B3 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B3 THEN Cnt := Cnt + 1; END_IF;

    B4 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B4 THEN Cnt := Cnt + 1; END_IF;

    B5 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B5 THEN Cnt := Cnt + 1; END_IF;

    B6 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B6 THEN Cnt := Cnt + 1; END_IF;

    B7 := (Work MOD 2) <> 0;
    IF B7 THEN Cnt := Cnt + 1; END_IF;

    ActiveCount := Cnt;
    AnyOn       := (Cnt > 0);
ELSIF ClearOnDisable THEN
    B0          := FALSE;
    B1          := FALSE;
    B2          := FALSE;
    B3          := FALSE;
    B4          := FALSE;
    B5          := FALSE;
    B6          := FALSE;
    B7          := FALSE;
    ByteVal     := 0;
    ActiveCount := 0;
    AnyOn       := FALSE;
END_IF;

END_FUNCTION_BLOCK
