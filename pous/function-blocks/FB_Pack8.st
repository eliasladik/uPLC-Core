FUNCTION_BLOCK FB_Pack8
VAR_INPUT
    B0 : BOOL := FALSE;
    B1 : BOOL := FALSE;
    B2 : BOOL := FALSE;
    B3 : BOOL := FALSE;
    B4 : BOOL := FALSE;
    B5 : BOOL := FALSE;
    B6 : BOOL := FALSE;
    B7 : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    OutReg      : UINT; (* 0..255 value for Modbus %MW / %QW *)
    ActiveCount : UINT; (* Number of TRUE inputs (0..8) *)
    AnyOn       : BOOL;
END_VAR
VAR
    Val : UINT;
    Cnt : UINT;
END_VAR

Val := 0;
Cnt := 0;

IF B0 THEN
    Val := Val + 1;
    Cnt := Cnt + 1;
END_IF;
IF B1 THEN
    Val := Val + 2;
    Cnt := Cnt + 1;
END_IF;
IF B2 THEN
    Val := Val + 4;
    Cnt := Cnt + 1;
END_IF;
IF B3 THEN
    Val := Val + 8;
    Cnt := Cnt + 1;
END_IF;
IF B4 THEN
    Val := Val + 16;
    Cnt := Cnt + 1;
END_IF;
IF B5 THEN
    Val := Val + 32;
    Cnt := Cnt + 1;
END_IF;
IF B6 THEN
    Val := Val + 64;
    Cnt := Cnt + 1;
END_IF;
IF B7 THEN
    Val := Val + 128;
    Cnt := Cnt + 1;
END_IF;

OutReg      := Val;
ActiveCount := Cnt;
AnyOn       := (Cnt > 0);

END_FUNCTION_BLOCK