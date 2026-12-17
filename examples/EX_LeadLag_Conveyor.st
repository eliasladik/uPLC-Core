(* =============================================================================
 * Example  : EX_LeadLag_Conveyor
 * Summary  : Scheduled dual-pump / blower lead-lag control with automatic
 *            failover, runtime counters, and a step-sequenced wash cycle.
 * Task     : Cyclic task with INTERVAL := T#50ms (DtSec := 0.05)
 * ============================================================================= *)

PROGRAM EX_LeadLag_Conveyor
VAR
    CurHour     : UINT := 12;
    CurMin      : UINT := 0;
    CurDay      : UINT := 1;
    BoostDemand : BOOL := FALSE;
    Pump1Fault  : BOOL := FALSE;
    Pump2Fault  : BOOL := FALSE;
    StartCycle  : BOOL := FALSE;
    SensorDone  : BOOL := FALSE;
    ResetSeq    : BOOL := FALSE;

    Pump1Out    : BOOL := FALSE;
    Pump2Out    : BOOL := FALSE;
    WashValve   : BOOL := FALSE;
    ServiceWarn : BOOL := FALSE;
    CurrentStep : INT := 0;

    Sched   : FB_TimeWindow;
    Pumps   : FB_LeadLag2;
    RunCnt1 : FB_RuntimeCounter;
    RunCnt2 : FB_RuntimeCounter;
    Seq     : FB_StepSeq;
    NextCnd : BOOL := FALSE;
END_VAR

Sched(
    Enable     := TRUE,
    CurHour    := CurHour,
    CurMin     := CurMin,
    CurDay     := CurDay,
    StartHour  := 6,
    StartMin   := 0,
    StopHour   := 22,
    StopMin    := 0,
    UseDayMask := TRUE,
    DayMask    := 31, (* Mon-Fri *)
    ForceOn    := FALSE,
    ForceOff   := FALSE
);

Pumps(
    Enable    := Sched.Q,
    CmdRun    := Sched.Q,
    BoostReq  := BoostDemand,
    Fault1    := Pump1Fault,
    Fault2    := Pump2Fault,
    AutoSwap  := TRUE,
    SwapPulse := FALSE
);
Pump1Out := Pumps.Run1;
Pump2Out := Pumps.Run2;

RunCnt1(Run := Pump1Out, DtSec := 0.05, ServiceHours := 500, LoadEn := FALSE, LoadSec := 0, Reset := FALSE);
RunCnt2(Run := Pump2Out, DtSec := 0.05, ServiceHours := 500, LoadEn := FALSE, LoadSec := 0, Reset := FALSE);
ServiceWarn := RunCnt1.ServiceDue OR RunCnt2.ServiceDue;

CASE Seq.Step OF
    0: NextCnd := StartCycle;
    1: NextCnd := SensorDone;
    2: NextCnd := SensorDone;
ELSE
    NextCnd := FALSE;
END_CASE;

Seq(
    Enable      := TRUE,
    Reset       := ResetSeq,
    NextStep    := NextCnd,
    EdgeMode    := TRUE,
    MaxStep     := 2,
    JumpEn      := FALSE,
    JumpTarget  := 0,
    StepTimeout := T#15s
);
CurrentStep := Seq.Step;
WashValve   := (Seq.Step = 1);

END_PROGRAM
