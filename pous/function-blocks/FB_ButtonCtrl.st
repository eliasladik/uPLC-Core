FUNCTION_BLOCK FB_ButtonCtrl
VAR_INPUT
    BtnIn         : BOOL;
    DebounceTime  : TIME := T#30ms;
    LongPressTime : TIME := T#1000ms;
END_VAR
VAR_OUTPUT
    State      : BOOL; (* Debounced current button state *)
    ShortPulse : BOOL; (* 1-scan pulse on release after short press *)
    LongPulse  : BOOL; (* 1-scan pulse when long-press threshold is reached *)
    LongActive : BOOL; (* TRUE while button remains held after long press *)
END_VAR
VAR
    T_On       : TON;
    T_Off      : TON;
    T_Long     : TON;
    R_Btn      : R_TRIG;
    F_Btn      : F_TRIG;
    R_Long     : R_TRIG;
    CleanState : BOOL;
    LongLatch  : BOOL;
END_VAR

T_On(IN := BtnIn, PT := DebounceTime);
T_Off(IN := NOT BtnIn, PT := DebounceTime);

IF T_On.Q THEN
    CleanState := TRUE;
ELSIF T_Off.Q THEN
    CleanState := FALSE;
END_IF;

R_Btn(CLK := CleanState);
F_Btn(CLK := CleanState);
T_Long(IN := CleanState, PT := LongPressTime);
R_Long(CLK := T_Long.Q);

ShortPulse := FALSE;
LongPulse  := FALSE;

IF R_Btn.Q THEN
    LongLatch := FALSE;
END_IF;

IF R_Long.Q THEN
    LongLatch := TRUE;
    LongPulse := TRUE;
END_IF;

IF F_Btn.Q AND NOT LongLatch THEN
    ShortPulse := TRUE;
END_IF;

State      := CleanState;
LongActive := LongLatch AND CleanState;

END_FUNCTION_BLOCK