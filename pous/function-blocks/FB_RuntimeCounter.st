FUNCTION_BLOCK FB_RuntimeCounter
VAR_INPUT
    Run          : BOOL;
    DtSec        : REAL := 0.05;  (* PLC task cycle time in seconds *)
    ServiceHours : UDINT := 100;  (* 0 = service alert disabled *)
    LoadEn       : BOOL := FALSE; (* Rising edge loads LoadSec *)
    LoadSec      : UDINT := 0;
    Reset        : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    TotalSec   : UDINT;
    Hours      : UDINT;
    Minutes    : UINT;
    Seconds    : UINT;
    ServiceDue : BOOL;
END_VAR
VAR
    R_Load   : R_TRIG;
    R_Reset  : R_TRIG;
    SecTotal : UDINT;
    AccSec   : REAL;
    EffDt    : REAL;
END_VAR

R_Load(CLK := LoadEn);
R_Reset(CLK := Reset);

IF R_Reset.Q THEN
    SecTotal := 0;
    AccSec   := 0.0;
ELSIF R_Load.Q THEN
    SecTotal := LoadSec;
    AccSec   := 0.0;
ELSIF Run THEN
    EffDt := ABS(DtSec);
    IF EffDt > 1.0 THEN
        EffDt := 1.0;
    END_IF;

    AccSec := AccSec + EffDt;
    IF AccSec >= 1.0 THEN
        AccSec   := AccSec - 1.0;
        SecTotal := SecTotal + 1;
    END_IF;
END_IF;

TotalSec   := SecTotal;
Hours      := SecTotal / 3600;
Minutes    := UDINT_TO_UINT((SecTotal MOD 3600) / 60);
Seconds    := UDINT_TO_UINT(SecTotal MOD 60);
ServiceDue := (ServiceHours > 0) AND (Hours >= ServiceHours);

END_FUNCTION_BLOCK