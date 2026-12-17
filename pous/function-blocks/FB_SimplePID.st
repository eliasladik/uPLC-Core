FUNCTION_BLOCK FB_SimplePID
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