(*
    FB_MotorControl
    ---------------------------------------------------------------------------
    Direct-on-line / VFD motor control with Auto and Manual modes, interlocks
    and run-feedback supervision.

    - Manual mode : HMI start / stop pulses
    - Auto mode   : AutoRunCmd from the sequence / process logic
    - Interlock   : must be TRUE to allow the motor to run (e.g. low-level, E-stop OK)
    - Fault       : set if run feedback does not match the command within
                    FeedbackTime, or if the drive trips. Latched until Reset.

    Language : IEC 61131-3 Structured Text
    Author   : Sami Arif
    License  : MIT
*)
FUNCTION_BLOCK FB_MotorControl
VAR_INPUT
    AutoMode      : BOOL;            (* TRUE = Auto, FALSE = Manual *)
    AutoRunCmd    : BOOL;            (* Run request in Auto mode *)
    ManStart      : BOOL;            (* Manual start pulse (HMI) *)
    ManStop       : BOOL;            (* Manual stop pulse (HMI) *)
    Interlock     : BOOL := TRUE;    (* TRUE = healthy, permitted to run *)
    RunFeedback   : BOOL;            (* Contactor / drive running feedback *)
    TripFeedback  : BOOL;            (* Overload / drive trip, TRUE = tripped *)
    Reset         : BOOL;            (* Fault reset pulse *)
    FeedbackTime  : TIME := T#5S;    (* Max. time for feedback to follow command *)
END_VAR
VAR_OUTPUT
    RunCmd        : BOOL;            (* Output to contactor / drive *)
    Running       : BOOL;            (* Confirmed running *)
    Fault         : BOOL;            (* Latched fault *)
    FailToStart   : BOOL;            (* Fault cause: no feedback after start *)
    FailToStop    : BOOL;            (* Fault cause: feedback still on after stop *)
    Tripped       : BOOL;            (* Fault cause: trip feedback *)
END_VAR
VAR
    ManLatch      : BOOL;            (* Manual run memory *)
    tonDiscrepancy: TON;             (* Command / feedback mismatch timer *)
END_VAR

(* --- Fault reset ------------------------------------------------------ *)
IF Reset THEN
    Fault       := FALSE;
    FailToStart := FALSE;
    FailToStop  := FALSE;
    Tripped     := FALSE;
END_IF

(* --- Manual run memory ------------------------------------------------- *)
IF AutoMode OR ManStop OR Fault OR NOT Interlock THEN
    ManLatch := FALSE;
ELSIF ManStart THEN
    ManLatch := TRUE;
END_IF

(* --- Run command ------------------------------------------------------- *)
IF AutoMode THEN
    RunCmd := AutoRunCmd AND Interlock AND NOT Fault;
ELSE
    RunCmd := ManLatch AND Interlock AND NOT Fault;
END_IF

(* --- Feedback supervision ---------------------------------------------- *)
tonDiscrepancy(IN := (RunCmd XOR RunFeedback), PT := FeedbackTime);

IF tonDiscrepancy.Q THEN
    IF RunCmd THEN
        FailToStart := TRUE;
    ELSE
        FailToStop := TRUE;
    END_IF
    Fault := TRUE;
END_IF

IF TripFeedback THEN
    Tripped := TRUE;
    Fault   := TRUE;
END_IF

(* A new fault removes the command in the same scan *)
IF Fault THEN
    RunCmd := FALSE;
END_IF

Running := RunCmd AND RunFeedback;

END_FUNCTION_BLOCK
