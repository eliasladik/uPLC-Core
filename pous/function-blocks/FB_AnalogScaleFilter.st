FUNCTION_BLOCK FB_AnalogScaleFilter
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