FUNCTION_BLOCK FB_AnalogToServo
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