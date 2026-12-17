FUNCTION_BLOCK FB_MotorPwmBoost
VAR_INPUT
    Enable      : BOOL := TRUE;
    SpeedPct    : REAL := 0.0;      (* Speed request 0.0 .. 100.0 % *)
    DeadbandPct : REAL := 1.0;      (* Below this threshold output is zero *)
    MinRunPct   : REAL := 30.0;     (* Minimum active PWM above deadband *)
    KickPct     : REAL := 100.0;    (* Kick-start pulse amplitude in % *)
    KickTime    : TIME := T#250ms;  (* T#0s disables kick-start *)
    MaxPwmRaw   : UINT := 65535;    (* 255 / 1023 / 65535 depending on target *)
END_VAR
VAR_OUTPUT
    PwmOut       : UINT;
    EffectivePct : REAL;
    Running      : BOOL;
    KickActive   : BOOL;
END_VAR
VAR
    EffSpeed  : REAL;
    EffDead   : REAL;
    EffMin    : REAL;
    EffKick   : REAL;
    Norm      : REAL;
    ScaledPct : REAL;
    OutPct    : REAL;
    ReqRun    : BOOL;
    Kicking   : BOOL;
    R_Run     : R_TRIG;
    T_Kick    : TON;
END_VAR

IF SpeedPct < 0.0 THEN
    EffSpeed := 0.0;
ELSIF SpeedPct > 100.0 THEN
    EffSpeed := 100.0;
ELSE
    EffSpeed := SpeedPct;
END_IF;

IF DeadbandPct < 0.0 THEN
    EffDead := 0.0;
ELSIF DeadbandPct > 99.0 THEN
    EffDead := 99.0;
ELSE
    EffDead := DeadbandPct;
END_IF;

IF MinRunPct < 0.0 THEN
    EffMin := 0.0;
ELSIF MinRunPct > 100.0 THEN
    EffMin := 100.0;
ELSE
    EffMin := MinRunPct;
END_IF;

IF KickPct < 0.0 THEN
    EffKick := 0.0;
ELSIF KickPct > 100.0 THEN
    EffKick := 100.0;
ELSE
    EffKick := KickPct;
END_IF;

ReqRun := Enable AND (EffSpeed > EffDead);
R_Run(CLK := ReqRun);

IF NOT ReqRun THEN
    Kicking := FALSE;
ELSIF R_Run.Q AND (KickTime > T#0s) THEN
    Kicking := TRUE;
END_IF;

T_Kick(IN := Kicking, PT := KickTime);

IF T_Kick.Q THEN
    Kicking := FALSE;
END_IF;

IF NOT ReqRun THEN
    OutPct := 0.0;
ELSIF Kicking THEN
    OutPct := EffKick;
ELSE
    Norm      := (EffSpeed - EffDead) / (100.0 - EffDead);
    ScaledPct := EffMin + Norm * (100.0 - EffMin);

    IF ScaledPct < 0.0 THEN
        OutPct := 0.0;
    ELSIF ScaledPct > 100.0 THEN
        OutPct := 100.0;
    ELSE
        OutPct := ScaledPct;
    END_IF;
END_IF;

EffectivePct := OutPct;
Running      := ReqRun;
KickActive   := Kicking;
PwmOut       := REAL_TO_UINT((OutPct / 100.0) * UINT_TO_REAL(MaxPwmRaw));

END_FUNCTION_BLOCK