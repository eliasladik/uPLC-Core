FUNCTION_BLOCK FB_LinearLUT5
VAR_INPUT
    InX   : REAL;
    X0    : REAL := 0.0;
    X1    : REAL := 1024.0;
    X2    : REAL := 2048.0;
    X3    : REAL := 3072.0;
    X4    : REAL := 4095.0;
    Y0    : REAL := 0.0;
    Y1    : REAL := 25.0;
    Y2    : REAL := 50.0;
    Y3    : REAL := 75.0;
    Y4    : REAL := 100.0;
    Clamp : BOOL := TRUE; (* TRUE = clamp to endpoints, FALSE = extrapolate *)
END_VAR
VAR_OUTPUT
    OutY       : REAL;
    OutOfRange : BOOL;
    Error      : BOOL;    (* TRUE = X0..X4 are not strictly ascending *)
END_VAR

IF NOT ((X0 < X1) AND (X1 < X2) AND (X2 < X3) AND (X3 < X4)) THEN
    Error      := TRUE;
    OutOfRange := FALSE;
    OutY       := 0.0;
ELSE
    Error      := FALSE;
    OutOfRange := (InX < X0) OR (InX > X4);

    IF InX <= X0 THEN
        IF Clamp THEN
            OutY := Y0;
        ELSE
            OutY := Y0 + ((InX - X0) / (X1 - X0)) * (Y1 - Y0);
        END_IF;
    ELSIF InX <= X1 THEN
        OutY := Y0 + ((InX - X0) / (X1 - X0)) * (Y1 - Y0);
    ELSIF InX <= X2 THEN
        OutY := Y1 + ((InX - X1) / (X2 - X1)) * (Y2 - Y1);
    ELSIF InX <= X3 THEN
        OutY := Y2 + ((InX - X2) / (X3 - X2)) * (Y3 - Y2);
    ELSIF InX <= X4 THEN
        OutY := Y3 + ((InX - X3) / (X4 - X3)) * (Y4 - Y3);
    ELSE
        IF Clamp THEN
            OutY := Y4;
        ELSE
            OutY := Y3 + ((InX - X3) / (X4 - X3)) * (Y4 - Y3);
        END_IF;
    END_IF;
END_IF;

END_FUNCTION_BLOCK