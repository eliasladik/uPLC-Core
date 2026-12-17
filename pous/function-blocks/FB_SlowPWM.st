FUNCTION_BLOCK FB_SlowPWM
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