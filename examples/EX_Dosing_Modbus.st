(* =============================================================================
 * Example  : EX_Dosing_Modbus
 * Summary  : Safe liquid dosing station combining button control, flow pulse
 *            totalizer, stall/feedback protection, alarm latching, and
 *            Modbus command/status word packing (FB_Unpack8 / FB_Pack8).
 * Task     : Cyclic task with INTERVAL := T#20ms (DtSec := 0.02)
 * ============================================================================= *)

PROGRAM EX_Dosing_Modbus
VAR
    StartBtnRaw  : BOOL := FALSE;
    FlowPulseRaw : BOOL := FALSE;
    PumpFeedback : BOOL := FALSE;
    ModbusCmdReg : UINT := 0;    (* Bit 0: RemoteStart, Bit 1: ResetBatch, Bit 2: Ack *)
    ModbusStsReg : UINT := 0;    (* Packed status bits exported to SCADA/HMI *)
    PumpRelayOut : BOOL := FALSE;
    BatchVolL    : REAL := 0.0;
    TotalVolL    : REAL := 0.0;

    CmdUnpack  : FB_Unpack8;
    StsPack    : FB_Pack8;
    StartBtn   : FB_ButtonCtrl;
    Doser      : FB_FlowTotalizer;
    PumpGuard  : FB_StallDetect;
    FaultAlarm : FB_AlarmLatch;

    BatchActive : BOOL := FALSE;
    StartPulse  : BOOL := FALSE;
    ResetPulse  : BOOL := FALSE;
    AckPulse    : BOOL := FALSE;
    R_Remote    : R_TRIG;
END_VAR

CmdUnpack(
    Enable         := TRUE,
    InReg          := ModbusCmdReg,
    UseHighByte    := FALSE,
    ClearOnDisable := TRUE
);

StartBtn(BtnIn := StartBtnRaw, DebounceTime := T#30ms, LongPressTime := T#1500ms);
R_Remote(CLK := CmdUnpack.B0);

StartPulse := StartBtn.ShortPulse OR R_Remote.Q;
ResetPulse := StartBtn.LongPulse OR CmdUnpack.B1;
AckPulse   := CmdUnpack.B2;

IF ResetPulse THEN
    BatchActive := FALSE;
ELSIF StartPulse AND (NOT FaultAlarm.AlarmLatched) THEN
    BatchActive := TRUE;
ELSIF Doser.BatchDone OR FaultAlarm.AlarmLatched THEN
    BatchActive := FALSE;
END_IF;

Doser(
    Enable        := BatchActive,
    UsePulseMode  := TRUE,
    PulseIn       := FlowPulseRaw,
    UnitsPerPulse := 0.1,
    RatePerMin    := 0.0,
    DtSec         := 0.02,
    BatchTarget   := 5.0,
    ResetBatch    := StartPulse OR ResetPulse,
    ResetTotal    := FALSE
);
BatchVolL := Doser.BatchVal;
TotalVolL := Doser.TotalVal;

PumpGuard(
    Enable        := TRUE,
    Cmd           := BatchActive AND (NOT Doser.BatchDone),
    Feedback      := PumpFeedback,
    PulseMode     := FALSE,
    StartupIgnore := T#500ms,
    Timeout       := T#3s,
    AutoReset     := FALSE,
    AckReset      := AckPulse
);
PumpRelayOut := PumpGuard.SafeCmd;

FaultAlarm(
    Enable    := TRUE,
    FaultIn   := PumpGuard.Fault,
    OnDelay   := T#100ms,
    AutoReset := FALSE,
    Ack       := AckPulse
);

StsPack(
    B0 := BatchActive,
    B1 := PumpRelayOut,
    B2 := Doser.BatchDone,
    B3 := FaultAlarm.AlarmLatched,
    B4 := FaultAlarm.Unacked,
    B5 := FALSE,
    B6 := FALSE,
    B7 := FALSE
);
ModbusStsReg := StsPack.OutReg;

END_PROGRAM
