FUNCTION_BLOCK FB_Median3
VAR_INPUT
    InVal : REAL;
    Reset : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    OutVal : REAL;
END_VAR
VAR
    S0          : REAL;
    S1          : REAL;
    S2          : REAL;
    Initialized : BOOL;
END_VAR

IF (NOT Initialized) OR Reset THEN
    S0          := InVal;
    S1          := InVal;
    S2          := InVal;
    Initialized := TRUE;
ELSE
    S2 := S1;
    S1 := S0;
    S0 := InVal;
END_IF;

IF (S0 >= S1) AND (S0 >= S2) THEN
    IF S1 >= S2 THEN
        OutVal := S1;
    ELSE
        OutVal := S2;
    END_IF;
ELSIF (S1 >= S0) AND (S1 >= S2) THEN
    IF S0 >= S2 THEN
        OutVal := S0;
    ELSE
        OutVal := S2;
    END_IF;
ELSE
    IF S0 >= S1 THEN
        OutVal := S0;
    ELSE
        OutVal := S1;
    END_IF;
END_IF;

END_FUNCTION_BLOCK