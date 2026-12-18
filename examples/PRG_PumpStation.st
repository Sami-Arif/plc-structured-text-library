(*
    PRG_PumpStation
    ---------------------------------------------------------------------------
    Example: two-pump wet-well / tank station using the library blocks.
    Pumps start at StartLevel and stop at StopLevel or on low-low level.

    Author  : Sami Arif
    License : MIT
*)
PROGRAM PRG_PumpStation
VAR
    (* Physical I/O – map to your hardware *)
    LT101_Raw   : INT;          (* Level transmitter, analog input *)
    P101_RunFb  : BOOL;         (* Pump 1 running feedback *)
    P101_Trip   : BOOL;         (* Pump 1 overload trip *)
    P102_RunFb  : BOOL;
    P102_Trip   : BOOL;
    P101_Start  : BOOL;         (* Output to pump 1 contactor *)
    P102_Start  : BOOL;

    (* HMI *)
    P101_Auto   : BOOL := TRUE;
    P102_Auto   : BOOL := TRUE;
    P101_ManStart, P101_ManStop : BOOL;
    P102_ManStart, P102_ManStop : BOOL;
    FaultReset  : BOOL;
    StartLevel  : REAL := 3.5;  (* m *)
    StopLevel   : REAL := 1.0;  (* m *)

    (* Internal *)
    Demand      : BOOL;
    fbLevel     : FB_AnalogScale;
    fbDuty      : FB_PumpDutyStandby;
    fbP101      : FB_MotorControl;
    fbP102      : FB_MotorControl;
END_VAR

(* Level measurement, 0..5 m *)
fbLevel(RawValue := INT_TO_REAL(LT101_Raw),
        RawMin := 0.0, RawMax := 27648.0,
        EuMin := 0.0, EuMax := 5.0,
        HHLimit := 4.6, HLimit := 4.2, LLimit := 0.8, LLLimit := 0.4,
        Hysteresis := 0.05);

(* Level control with hysteresis between start and stop levels *)
IF fbLevel.SensorFault OR fbLevel.AlarmLL OR fbLevel.Value <= StopLevel THEN
    Demand := FALSE;
ELSIF fbLevel.Value >= StartLevel THEN
    Demand := TRUE;
END_IF

(* Duty / standby selection *)
fbDuty(Demand      := Demand,
       P1Available := P101_Auto AND NOT fbP101.Fault,
       P2Available := P102_Auto AND NOT fbP102.Fault,
       P1Running   := fbP101.Running,
       P2Running   := fbP102.Running);

(* Pump 1 *)
fbP101(AutoMode     := P101_Auto,
       AutoRunCmd   := fbDuty.P1Cmd,
       ManStart     := P101_ManStart,
       ManStop      := P101_ManStop,
       Interlock    := NOT fbLevel.AlarmLL AND NOT fbLevel.SensorFault,
       RunFeedback  := P101_RunFb,
       TripFeedback := P101_Trip,
       Reset        := FaultReset,
       FeedbackTime := T#5S);
P101_Start := fbP101.RunCmd;

(* Pump 2 *)
fbP102(AutoMode     := P102_Auto,
       AutoRunCmd   := fbDuty.P2Cmd,
       ManStart     := P102_ManStart,
       ManStop      := P102_ManStop,
       Interlock    := NOT fbLevel.AlarmLL AND NOT fbLevel.SensorFault,
       RunFeedback  := P102_RunFb,
       TripFeedback := P102_Trip,
       Reset        := FaultReset,
       FeedbackTime := T#5S);
P102_Start := fbP102.RunCmd;

END_PROGRAM
