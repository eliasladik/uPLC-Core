(* =============================================================================
 * Example  : EX_ServoEncoder
 * Summary  : Manual smooth positioning of an RC servo using a rotary EC11
 *            quadrature encoder and asymmetric ramp limiter.
 * Task     : Fast cyclic task with INTERVAL := T#5ms (DtSec := 0.005)
 * Note     : Hardware PWM pin must be configured to 50 Hz.
 * ============================================================================= *)

PROGRAM EX_ServoEncoder
VAR
    EncChA    : BOOL := FALSE;
    EncChB    : BOOL := FALSE;
    EncBtnRaw : BOOL := FALSE;
    ServoPwm  : UINT := 0;

    Enc      : FB_QuadEncoder;
    HomeBtn  : FB_ButtonCtrl;
    Ramp     : FB_RampGen;
    ServoDrv : FB_AnalogToServo;
END_VAR

HomeBtn(BtnIn := EncBtnRaw, DebounceTime := T#20ms, LongPressTime := T#1200ms);

Enc(
    Enable    := TRUE,
    ChA       := EncChA,
    ChB       := EncChB,
    InvertDir := FALSE,
    Divisor   := 4,
    MinPos    := 0,
    MaxPos    := 180,
    LoadEn    := HomeBtn.ShortPulse,
    LoadPos   := 90,
    Reset     := FALSE
);

Ramp(
    Target      := INT_TO_REAL(Enc.Position),
    MaxStepUp   := 90.0,
    MaxStepDown := 90.0,
    DtSec       := 0.005,
    Reset       := HomeBtn.LongPulse,
    ResetVal    := 90.0
);

ServoDrv(
    Enable       := TRUE,
    AngleDeg     := Ramp.OutVal,
    HomeDeg      := 90.0,
    OffOnDisable := FALSE,
    MinDeg       := 0.0,
    MaxDeg       := 180.0,
    MinPulseMs   := 0.5,
    MaxPulseMs   := 2.5,
    PwmFreqHz    := 50.0,
    PwmMaxRaw    := 65535,
    Invert       := FALSE
);
ServoPwm := ServoDrv.PwmOut;

END_PROGRAM
