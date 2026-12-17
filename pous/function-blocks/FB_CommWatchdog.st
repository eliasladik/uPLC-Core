FUNCTION_BLOCK FB_CommWatchdog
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