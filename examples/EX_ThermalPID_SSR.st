(* =============================================================================
 * Example  : EX_ThermalPID_SSR
 * Summary  : Complete temperature control loop with median spike rejection,
 *            sensor wire-fault diagnostics, EMA smoothing, PID + slow PWM SSR,
 *            communication heartbeat watchdog, and latched alarm output.
 * Task     : Cyclic task with INTERVAL := T#50ms (DtSec := 0.05)
 * ============================================================================= *)

PROGRAM EX_ThermalPID_SSR
VAR
    (* Replace with physical/Modbus locations in your OpenPLC project *)
    RawTempAdc    : UINT := 2048;
    SetpointC     : REAL := 60.0;
    CommHeartbeat : BOOL := FALSE;
    AckBtnRaw     : BOOL := FALSE;
    HeaterSsrOut  : BOOL := FALSE;
    AlarmLedOut   : BOOL := FALSE;
    TempOutC      : REAL := 0.0;
    SystemFault   : BOOL := FALSE;

    MedFilter : FB_Median3;
    DiagCheck : FB_SensorDiag;
    ScaleFilt : FB_AnalogScaleFilter;
    TempPID   : FB_SimplePID;
    SsrPwm    : FB_SlowPWM;
    CommWD    : FB_CommWatchdog;
    AckBtn    : FB_ButtonCtrl;
    AlarmLat  : FB_AlarmLatch;
    StatusLed : FB_BlinkPattern;

    HeatEnable : BOOL := FALSE;
END_VAR

AckBtn(BtnIn := AckBtnRaw, DebounceTime := T#30ms, LongPressTime := T#1000ms);

CommWD(
    Enable      := TRUE,
    Heartbeat   := CommHeartbeat,
    Timeout     := T#5s,
    AutoRecover := FALSE,
    AckReset    := AckBtn.ShortPulse
);

MedFilter(InVal := UINT_TO_REAL(RawTempAdc), Reset := FALSE);

DiagCheck(
    Enable           := TRUE,
    Val              := MedFilter.OutVal,
    LowFaultLim      := 20.0,
    HighFaultLim     := 4075.0,
    RangeDelay       := T#500ms,
    EnableStuckCheck := TRUE,
    MinDelta         := 1.0,
    StuckTime        := T#60s,
    SafeValue        := 0.0
);

ScaleFilt(
    RawVal := REAL_TO_UINT(DiagCheck.OutVal),
    RawMin := 0.0,
    RawMax := 4095.0,
    EngMin := 0.0,
    EngMax := 150.0,
    Alpha  := 0.2,
    Clamp  := TRUE,
    Reset  := FALSE
);
TempOutC := ScaleFilt.OutVal;

AlarmLat(
    Enable    := TRUE,
    FaultIn   := DiagCheck.AnyFault OR CommWD.SafeMode,
    OnDelay   := T#250ms,
    AutoReset := FALSE,
    Ack       := AckBtn.ShortPulse
);
SystemFault := AlarmLat.AlarmLatched;

HeatEnable := (NOT CommWD.SafeMode) AND (NOT DiagCheck.AnyFault) AND (NOT AlarmLat.AlarmLatched);

TempPID(
    Enable     := HeatEnable,
    ManualMode := FALSE,
    ManualOut  := 0.0,
    SP         := SetpointC,
    PV         := ScaleFilt.OutVal,
    Kp         := 4.0,
    Ki         := 0.15,
    Kd         := 1.5,
    DtSec      := 0.05,
    Deadband   := 0.2,
    OutMin     := 0.0,
    OutMax     := 100.0,
    Reverse    := FALSE
);

SsrPwm(
    Enable      := HeatEnable,
    Duty        := TempPID.OutVal,
    PeriodSec   := 2.0,
    MinPulseSec := 0.1,
    DtSec       := 0.05
);
HeaterSsrOut := SsrPwm.Q;

StatusLed(
    Enable  := AlarmLat.Unacked,
    TimeOn  := T#200ms,
    TimeOff := T#200ms
);
AlarmLedOut := StatusLed.Q OR (AlarmLat.AlarmLatched AND NOT AlarmLat.Unacked);

END_PROGRAM
