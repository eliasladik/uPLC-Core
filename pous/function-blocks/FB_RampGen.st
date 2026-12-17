FUNCTION_BLOCK FB_RampGen
VAR_INPUT
    Target      : REAL;
    MaxStepUp   : REAL := 50.0; (* Maximum upward change per second *)
    MaxStepDown : REAL := 50.0; (* Maximum downward change per second *)
    DtSec       : REAL := 0.05; (* PLC task cycle time in seconds *)
    Reset       : BOOL := FALSE;
    ResetVal    : REAL := 0.0;
END_VAR
VAR_OUTPUT
    OutVal   : REAL;
    AtTarget : BOOL;
END_VAR
VAR
    Current  : REAL;
    StepUp   : REAL;
    StepDown : REAL;
END_VAR

StepUp   := ABS(MaxStepUp) * ABS(DtSec);
StepDown := ABS(MaxStepDown) * ABS(DtSec);

IF Reset THEN
    Current := ResetVal;
ELSIF Current < Target THEN
    Current := Current + StepUp;
    IF Current > Target THEN
        Current := Target;
    END_IF;
ELSIF Current > Target THEN
    Current := Current - StepDown;
    IF Current < Target THEN
        Current := Target;
    END_IF;
END_IF;

OutVal   := Current;
AtTarget := (Current = Target);

END_FUNCTION_BLOCK