FUNCTION_BLOCK FB_StallDetect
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