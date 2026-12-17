FUNCTION_BLOCK FB_TimeWindow
VAR_INPUT
    Enable     : BOOL := TRUE;
    CurHour    : UINT := 0;     (* 0..23 *)
    CurMin     : UINT := 0;     (* 0..59 *)
    CurDay     : UINT := 1;     (* 1 = Mon .. 7 = Sun *)
    StartHour  : UINT := 6;
    StartMin   : UINT := 0;
    StopHour   : UINT := 22;
    StopMin    : UINT := 0;
    UseDayMask : BOOL := FALSE;
    DayMask    : UINT := 127;   (* Bit 0 = Mon .. Bit 6 = Sun, e.g. 31 = Mon-Fri *)
    ForceOn    : BOOL := FALSE;
    ForceOff   : BOOL := FALSE; (* Highest priority override *)
END_VAR
VAR_OUTPUT
    Q        : BOOL;
    InWindow : BOOL;
    TimeErr  : BOOL;
END_VAR
VAR
    CurTotal   : UINT;
    StartTotal : UINT;
    StopTotal  : UINT;
    CheckDay   : UINT;
    DayDiv     : UINT;
    TimeMatch  : BOOL;
    DayMatch   : BOOL;
END_VAR

TimeErr := (CurHour > 23) OR (CurMin > 59) OR
           (StartHour > 23) OR (StartMin > 59) OR
           (StopHour > 23) OR (StopMin > 59) OR
           (UseDayMask AND ((CurDay < 1) OR (CurDay > 7)));

IF TimeErr THEN
    InWindow := FALSE;
ELSE
    CurTotal   := (CurHour * 60) + CurMin;
    StartTotal := (StartHour * 60) + StartMin;
    StopTotal  := (StopHour * 60) + StopMin;
    CheckDay   := CurDay;

    IF StartTotal = StopTotal THEN
        TimeMatch := FALSE;
    ELSIF StartTotal < StopTotal THEN
        TimeMatch := (CurTotal >= StartTotal) AND (CurTotal < StopTotal);
    ELSE
        IF CurTotal >= StartTotal THEN
            TimeMatch := TRUE;
            CheckDay  := CurDay;
        ELSIF CurTotal < StopTotal THEN
            TimeMatch := TRUE;
            IF CurDay = 1 THEN
                CheckDay := 7;
            ELSE
                CheckDay := CurDay - 1;
            END_IF;
        ELSE
            TimeMatch := FALSE;
        END_IF;
    END_IF;

    IF NOT UseDayMask THEN
        DayMatch := TRUE;
    ELSE
        CASE CheckDay OF
            1: DayDiv := 1;
            2: DayDiv := 2;
            3: DayDiv := 4;
            4: DayDiv := 8;
            5: DayDiv := 16;
            6: DayDiv := 32;
            7: DayDiv := 64;
        ELSE
            DayDiv := 0;
        END_CASE;

        IF DayDiv > 0 THEN
            DayMatch := ((DayMask / DayDiv) MOD 2) <> 0;
        ELSE
            DayMatch := FALSE;
        END_IF;
    END_IF;

    InWindow := TimeMatch AND DayMatch;
END_IF;

IF (NOT Enable) OR ForceOff THEN
    Q := FALSE;
ELSIF ForceOn THEN
    Q := TRUE;
ELSE
    Q := InWindow;
END_IF;

END_FUNCTION_BLOCK