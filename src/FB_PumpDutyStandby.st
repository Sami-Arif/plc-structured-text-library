(*
    FB_PumpDutyStandby
    ---------------------------------------------------------------------------
    Duty / standby selection for two pumps.

    - On every new demand the pump with fewer run hours becomes duty
      (wear equalisation).
    - If the duty pump becomes unavailable while running (trip, fail to start,
      taken out of Auto), the standby pump takes over automatically.
    - ForceDuty lets the operator fix the duty pump (0 = auto, 1 = P1, 2 = P2).
    - Run hours are accumulated internally in seconds (UDINT), and can be
      preset from retained values with PresetHours.

    Pump commands are intended to feed FB_MotorControl.AutoRunCmd.

    Language : IEC 61131-3 Structured Text
    Author   : Sami Arif
    License  : MIT
*)
FUNCTION_BLOCK FB_PumpDutyStandby
VAR_INPUT
    Demand        : BOOL;            (* Process requests one pump running *)
    P1Available   : BOOL;            (* Pump 1 in Auto and not faulted *)
    P2Available   : BOOL;            (* Pump 2 in Auto and not faulted *)
    P1Running     : BOOL;            (* Pump 1 running feedback *)
    P2Running     : BOOL;            (* Pump 2 running feedback *)
    ForceDuty     : INT := 0;        (* 0 = auto select, 1 = Pump 1, 2 = Pump 2 *)
    PresetHours   : BOOL;            (* Load P1PresetSec / P2PresetSec *)
    P1PresetSec   : UDINT;
    P2PresetSec   : UDINT;
END_VAR
VAR_OUTPUT
    P1Cmd         : BOOL;
    P2Cmd         : BOOL;
    DutyPump      : INT;             (* 1 or 2, 0 = none *)
    P1RunSec      : UDINT;           (* Accumulated run time, seconds *)
    P2RunSec      : UDINT;
    NoPumpAvail   : BOOL;            (* Demand present but no pump available *)
END_VAR
VAR
    DemandOld     : BOOL;
    tonSecond     : TON;
END_VAR

(* --- Run-hour accumulation (1 s base) --------------------------------- *)
IF PresetHours THEN
    P1RunSec := P1PresetSec;
    P2RunSec := P2PresetSec;
END_IF

tonSecond(IN := NOT tonSecond.Q, PT := T#1S);
IF tonSecond.Q THEN
    IF P1Running THEN P1RunSec := P1RunSec + 1; END_IF
    IF P2Running THEN P2RunSec := P2RunSec + 1; END_IF
END_IF

(* --- Duty selection on new demand ------------------------------------- *)
IF Demand AND NOT DemandOld THEN
    IF ForceDuty = 1 THEN
        DutyPump := 1;
    ELSIF ForceDuty = 2 THEN
        DutyPump := 2;
    ELSIF P1RunSec <= P2RunSec THEN
        DutyPump := 1;
    ELSE
        DutyPump := 2;
    END_IF
END_IF
DemandOld := Demand;

(* --- Changeover when the duty pump is not available -------------------- *)
IF DutyPump = 1 AND NOT P1Available AND P2Available THEN
    DutyPump := 2;
ELSIF DutyPump = 2 AND NOT P2Available AND P1Available THEN
    DutyPump := 1;
ELSIF DutyPump = 0 THEN
    IF P1Available THEN
        DutyPump := 1;
    ELSIF P2Available THEN
        DutyPump := 2;
    END_IF
END_IF

(* --- Commands ---------------------------------------------------------- *)
P1Cmd := Demand AND DutyPump = 1 AND P1Available;
P2Cmd := Demand AND DutyPump = 2 AND P2Available;

NoPumpAvail := Demand AND NOT P1Available AND NOT P2Available;

END_FUNCTION_BLOCK
