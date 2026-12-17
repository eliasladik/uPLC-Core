FUNCTION_BLOCK FB_AlarmLatch
VAR_INPUT
    Enable    : BOOL := TRUE;
    FaultIn   : BOOL;
    OnDelay   : TIME := T#500ms; (* Glitch filter delay *)
    AutoReset : BOOL := FALSE;   (* TRUE = clears without Ack once fault ends *)
    Ack       : BOOL;            (* Acknowledge input - rising edge *)
END_VAR
VAR_OUTPUT
    AlarmActive   : BOOL; (* Fault currently present *)
    AlarmLatched  : BOOL; (* Alarm active or awaiting Ack *)
    Unacked       : BOOL; (* Unacknowledged alarm flag for buzzer/blink *)
    NewAlarmPulse : BOOL; (* 1-scan pulse when new alarm triggers *)
END_VAR
VAR
    T_Delay : TON;
    R_Alarm : R_TRIG;
    R_Ack   : R_TRIG;
    Latched : BOOL;
    Acked   : BOOL;
END_VAR

T_Delay(IN := Enable AND FaultIn, PT := OnDelay);
R_Alarm(CLK := T_Delay.Q);
R_Ack(CLK := Ack);

NewAlarmPulse := FALSE;

IF NOT Enable THEN
    Latched := FALSE;
    Acked   := FALSE;
ELSE
    IF R_Alarm.Q THEN
        Latched       := TRUE;
        Acked         := FALSE;
        NewAlarmPulse := TRUE;
    END_IF;

    IF R_Ack.Q THEN
        Acked := TRUE;
    END_IF;

    IF (NOT T_Delay.Q) AND (Acked OR AutoReset) THEN
        Latched := FALSE;
        Acked   := FALSE;
    END_IF;
END_IF;

AlarmActive  := T_Delay.Q;
AlarmLatched := Latched;
Unacked      := Latched AND (NOT Acked);

END_FUNCTION_BLOCK