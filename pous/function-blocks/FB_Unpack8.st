FUNCTION_BLOCK FB_Unpack8
VAR_INPUT
    Enable         : BOOL := TRUE;
    InReg          : UINT;
    UseHighByte    : BOOL := FALSE; (* FALSE = bits 0..7, TRUE = bits 8..15 *)
    ClearOnDisable : BOOL := TRUE;
END_VAR
VAR_OUTPUT
    B0          : BOOL;
    B1          : BOOL;
    B2          : BOOL;
    B3          : BOOL;
    B4          : BOOL;
    B5          : BOOL;
    B6          : BOOL;
    B7          : BOOL;
    ByteVal     : UINT; (* Extracted byte value 0..255 *)
    ActiveCount : UINT;
    AnyOn       : BOOL;
END_VAR
VAR
    Work : UINT;
    Cnt  : UINT;
END_VAR

IF Enable THEN
    IF UseHighByte THEN
        Work := (InReg / 256) MOD 256;
    ELSE
        Work := InReg MOD 256;
    END_IF;

    ByteVal := Work;
    Cnt     := 0;

    B0 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B0 THEN Cnt := Cnt + 1; END_IF;

    B1 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B1 THEN Cnt := Cnt + 1; END_IF;

    B2 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B2 THEN Cnt := Cnt + 1; END_IF;

    B3 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B3 THEN Cnt := Cnt + 1; END_IF;

    B4 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B4 THEN Cnt := Cnt + 1; END_IF;

    B5 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B5 THEN Cnt := Cnt + 1; END_IF;

    B6 := (Work MOD 2) <> 0;
    Work := Work / 2;
    IF B6 THEN Cnt := Cnt + 1; END_IF;

    B7 := (Work MOD 2) <> 0;
    IF B7 THEN Cnt := Cnt + 1; END_IF;

    ActiveCount := Cnt;
    AnyOn       := (Cnt > 0);
ELSIF ClearOnDisable THEN
    B0          := FALSE;
    B1          := FALSE;
    B2          := FALSE;
    B3          := FALSE;
    B4          := FALSE;
    B5          := FALSE;
    B6          := FALSE;
    B7          := FALSE;
    ByteVal     := 0;
    ActiveCount := 0;
    AnyOn       := FALSE;
END_IF;

END_FUNCTION_BLOCK