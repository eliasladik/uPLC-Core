FUNCTION_BLOCK FB_QuadEncoder
VAR_INPUT
    Enable    : BOOL := TRUE;
    ChA       : BOOL;
    ChB       : BOOL;
    InvertDir : BOOL := FALSE;
    Divisor   : INT := 4;      (* 4 = 1 step per EC11 detent, 1 = full 4x resolution *)
    MinPos    : INT := 0;
    MaxPos    : INT := 100;
    LoadEn    : BOOL := FALSE; (* Rising edge loads LoadPos *)
    LoadPos   : INT := 0;
    Reset     : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    Position : INT;
    StepUp   : BOOL; (* 1-scan pulse when incremented *)
    StepDown : BOOL; (* 1-scan pulse when decremented *)
    AtMin    : BOOL;
    AtMax    : BOOL;
END_VAR
VAR
    PrevState   : INT;
    CurState    : INT;
    Trans       : INT;
    Delta       : INT;
    SubCount    : INT;
    EffDiv      : INT;
    SafeMin     : INT;
    SafeMax     : INT;
    CurPos      : INT;
    R_Load      : R_TRIG;
    Initialized : BOOL;
END_VAR

IF MinPos <= MaxPos THEN
    SafeMin := MinPos;
    SafeMax := MaxPos;
ELSE
    SafeMin := MaxPos;
    SafeMax := MinPos;
END_IF;

IF Divisor < 1 THEN
    EffDiv := 1;
ELSE
    EffDiv := Divisor;
END_IF;

CurState := 0;
IF ChA THEN
    CurState := CurState + 2;
END_IF;
IF ChB THEN
    CurState := CurState + 1;
END_IF;

R_Load(CLK := LoadEn);
StepUp   := FALSE;
StepDown := FALSE;

IF Reset THEN
    CurPos      := 0;
    SubCount    := 0;
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF R_Load.Q THEN
    CurPos      := LoadPos;
    SubCount    := 0;
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF NOT Initialized THEN
    PrevState   := CurState;
    Initialized := TRUE;
ELSIF Enable THEN
    Trans := (PrevState * 4) + CurState;

    CASE Trans OF
        1, 7, 14, 8:
            Delta := 1;
        2, 11, 13, 4:
            Delta := -1;
    ELSE
        Delta := 0;
    END_CASE;

    IF InvertDir THEN
        Delta := -Delta;
    END_IF;

    SubCount  := SubCount + Delta;
    PrevState := CurState;

    IF SubCount >= EffDiv THEN
        SubCount := SubCount - EffDiv;
        IF CurPos < SafeMax THEN
            CurPos := CurPos + 1;
            StepUp := TRUE;
        ELSE
            SubCount := 0;
        END_IF;
    ELSIF SubCount <= (-EffDiv) THEN
        SubCount := SubCount + EffDiv;
        IF CurPos > SafeMin THEN
            CurPos   := CurPos - 1;
            StepDown := TRUE;
        ELSE
            SubCount := 0;
        END_IF;
    END_IF;
ELSE
    PrevState := CurState;
END_IF;

IF CurPos < SafeMin THEN
    CurPos := SafeMin;
ELSIF CurPos > SafeMax THEN
    CurPos := SafeMax;
END_IF;

Position := CurPos;
AtMin    := (CurPos <= SafeMin);
AtMax    := (CurPos >= SafeMax);

END_FUNCTION_BLOCK