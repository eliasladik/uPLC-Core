FUNCTION_BLOCK FB_HysteresisRelay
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