FUNCTION_BLOCK FB_LeadLag2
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