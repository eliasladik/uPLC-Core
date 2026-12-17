FUNCTION_BLOCK FB_BlinkPattern
VAR_INPUT
    Enable  : BOOL;
    TimeOn  : TIME := T#500ms;
    TimeOff : TIME := T#500ms;
END_VAR
VAR_OUTPUT
    Q : BOOL;
END_VAR
VAR
    OutState : BOOL;
    T_On     : TON;
    T_Off    : TON;
    R_En     : R_TRIG;
END_VAR

R_En(CLK := Enable);

IF NOT Enable THEN
    OutState := FALSE;
    T_On(IN := FALSE, PT := TimeOn);
    T_Off(IN := FALSE, PT := TimeOff);
ELSE
    IF R_En.Q THEN
        OutState := TRUE;
    END_IF;

    T_On(IN := OutState, PT := TimeOn);
    T_Off(IN := NOT OutState, PT := TimeOff);

    IF OutState AND T_On.Q THEN
        OutState := FALSE;
    ELSIF (NOT OutState) AND T_Off.Q THEN
        OutState := TRUE;
    END_IF;
END_IF;

Q := OutState;

END_FUNCTION_BLOCK