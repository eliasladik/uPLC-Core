FUNCTION_BLOCK FB_StepSeq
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