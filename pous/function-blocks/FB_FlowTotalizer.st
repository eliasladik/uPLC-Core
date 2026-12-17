FUNCTION_BLOCK FB_FlowTotalizer
VAR_INPUT
    Enable        : BOOL := TRUE;
    UsePulseMode  : BOOL := TRUE;    (* TRUE = PulseIn edges, FALSE = RatePerMin *)
    PulseIn       : BOOL := FALSE;
    UnitsPerPulse : REAL := 1.0;     (* e.g. liters per pulse *)
    RatePerMin    : REAL := 0.0;     (* Flow rate in units per minute *)
    DtSec         : REAL := 0.05;    (* PLC task cycle time in seconds *)
    BatchTarget   : REAL := 0.0;     (* Target batch size, 0.0 = disabled *)
    ResetBatch    : BOOL := FALSE;   (* Rising edge clears BatchVal only *)
    ResetTotal    : BOOL := FALSE;   (* Rising edge clears all totals *)
END_VAR
VAR_OUTPUT
    TotalVal   : REAL;
    BatchVal   : REAL;
    Remaining  : REAL;
    BatchDone  : BOOL;
    PulseCount : UDINT;
END_VAR
VAR
    R_Pulse      : R_TRIG;
    R_ResetBatch : R_TRIG;
    R_ResetTotal : R_TRIG;
    Tot          : REAL;
    Bat          : REAL;
    Pulses       : UDINT;
    Delta        : REAL;
END_VAR

R_Pulse(CLK := PulseIn);
R_ResetBatch(CLK := ResetBatch);
R_ResetTotal(CLK := ResetTotal);

IF R_ResetTotal.Q THEN
    Tot    := 0.0;
    Bat    := 0.0;
    Pulses := 0;
ELSIF R_ResetBatch.Q THEN
    Bat := 0.0;
ELSIF Enable THEN
    Delta := 0.0;

    IF UsePulseMode THEN
        IF R_Pulse.Q THEN
            Delta  := ABS(UnitsPerPulse);
            Pulses := Pulses + 1;
        END_IF;
    ELSE
        IF RatePerMin > 0.0 THEN
            Delta := RatePerMin * (ABS(DtSec) / 60.0);
        END_IF;
    END_IF;

    Tot := Tot + Delta;
    Bat := Bat + Delta;
END_IF;

TotalVal   := Tot;
BatchVal   := Bat;
PulseCount := Pulses;

IF BatchTarget > 0.0 THEN
    IF Bat >= BatchTarget THEN
        BatchDone := TRUE;
        Remaining := 0.0;
    ELSE
        BatchDone := FALSE;
        Remaining := BatchTarget - Bat;
    END_IF;
ELSE
    BatchDone := FALSE;
    Remaining := 0.0;
END_IF;

END_FUNCTION_BLOCK