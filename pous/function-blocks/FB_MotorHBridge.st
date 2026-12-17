FUNCTION_BLOCK FB_MotorHBridge
VAR_INPUT
    Enable      : BOOL := TRUE;
    CmdFwd      : BOOL;
    CmdRev      : BOOL;
    LimitFwd    : BOOL := FALSE;     (* TRUE = forward limit switch active *)
    LimitRev    : BOOL := FALSE;     (* TRUE = reverse limit switch active *)
    SpeedPct    : REAL := 100.0;     (* Speed setpoint 0.0 .. 100.0 % *)
    MaxPwmRaw   : UINT := 65535;     (* 255 / 1023 / 65535 depending on target *)
    DeadTime    : TIME := T#200ms;   (* Pause before reversing direction *)
    BrakeOnStop : BOOL := FALSE;     (* Use only with integrated H-bridge ICs *)
END_VAR
VAR_OUTPUT
    OutFwd      : BOOL; (* IN1 pin *)
    OutRev      : BOOL; (* IN2 pin *)
    PwmOut      : UINT; (* %QW PWM output *)
    Direction   : INT;  (* 0 = stop, 1 = forward, -1 = reverse *)
    Switching   : BOOL; (* Dead-time transition active *)
    ConflictErr : BOOL; (* Both CmdFwd and CmdRev asserted *)
END_VAR
VAR
    TargetDir     : INT;
    CurDir        : INT;
    LastActiveDir : INT;
    T_Idle        : TON;
    EffSpeed      : REAL;
    IsSwitching   : BOOL;
END_VAR

T_Idle(IN := (CurDir = 0), PT := DeadTime);

ConflictErr := CmdFwd AND CmdRev;
IsSwitching := FALSE;

IF (NOT Enable) OR ConflictErr THEN
    TargetDir := 0;
ELSIF CmdFwd AND (NOT LimitFwd) THEN
    TargetDir := 1;
ELSIF CmdRev AND (NOT LimitRev) THEN
    TargetDir := -1;
ELSE
    TargetDir := 0;
END_IF;

IF TargetDir = 0 THEN
    CurDir := 0;
ELSIF CurDir = TargetDir THEN
    CurDir := TargetDir;
ELSIF CurDir <> 0 THEN
    CurDir      := 0;
    IsSwitching := TRUE;
ELSE
    IF (LastActiveDir = 0) OR (TargetDir = LastActiveDir) OR T_Idle.Q THEN
        CurDir        := TargetDir;
        LastActiveDir := TargetDir;
    ELSE
        IsSwitching := TRUE;
    END_IF;
END_IF;

IF SpeedPct < 0.0 THEN
    EffSpeed := 0.0;
ELSIF SpeedPct > 100.0 THEN
    EffSpeed := 100.0;
ELSE
    EffSpeed := SpeedPct;
END_IF;

IF CurDir = 1 THEN
    OutFwd := TRUE;
    OutRev := FALSE;
    PwmOut := REAL_TO_UINT((EffSpeed / 100.0) * UINT_TO_REAL(MaxPwmRaw));
ELSIF CurDir = -1 THEN
    OutFwd := FALSE;
    OutRev := TRUE;
    PwmOut := REAL_TO_UINT((EffSpeed / 100.0) * UINT_TO_REAL(MaxPwmRaw));
ELSIF BrakeOnStop AND Enable AND (NOT ConflictErr) AND (NOT IsSwitching) THEN
    OutFwd := TRUE;
    OutRev := TRUE;
    PwmOut := MaxPwmRaw;
ELSE
    OutFwd := FALSE;
    OutRev := FALSE;
    PwmOut := 0;
END_IF;

Direction := CurDir;
Switching := IsSwitching;

END_FUNCTION_BLOCK