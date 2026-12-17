FUNCTION_BLOCK FB_SensorDiag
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