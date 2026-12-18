(*
    FB_ValveControl
    ---------------------------------------------------------------------------
    On/off valve (solenoid or motorised) with open/closed limit switches,
    Auto / Manual modes and travel-time supervision.

    - Single OpenCmd output (de-energise to close). For double-acting
      actuators use OpenCmd for "open" and NOT OpenCmd for "close".
    - Fault is set if the valve does not reach the commanded position within
      TravelTime, or if both limit switches are active. Latched until Reset.
    - On fault the valve goes to its safe state (SafeOpen = FALSE -> closed).

    Language : IEC 61131-3 Structured Text
    Author   : Sami Arif
    License  : MIT
*)
FUNCTION_BLOCK FB_ValveControl
VAR_INPUT
    AutoMode      : BOOL;            (* TRUE = Auto, FALSE = Manual *)
    AutoOpenCmd   : BOOL;            (* Open request in Auto mode *)
    ManOpen       : BOOL;            (* Manual open pulse (HMI) *)
    ManClose      : BOOL;            (* Manual close pulse (HMI) *)
    Interlock     : BOOL := TRUE;    (* TRUE = permitted to open *)
    ZSO           : BOOL;            (* Open limit switch *)
    ZSC           : BOOL;            (* Closed limit switch *)
    Reset         : BOOL;            (* Fault reset pulse *)
    TravelTime    : TIME := T#20S;   (* Max. stroke time *)
    SafeOpen      : BOOL := FALSE;   (* Position on fault: FALSE = closed *)
END_VAR
VAR_OUTPUT
    OpenCmd       : BOOL;            (* Output to solenoid / actuator *)
    IsOpen        : BOOL;            (* Confirmed open *)
    IsClosed      : BOOL;            (* Confirmed closed *)
    Travelling    : BOOL;            (* Moving between positions *)
    Fault         : BOOL;            (* Latched fault *)
    FailToOpen    : BOOL;
    FailToClose   : BOOL;
    LimitError    : BOOL;            (* Both limit switches active *)
END_VAR
VAR
    ManLatch      : BOOL;
    tonTravel     : TON;
END_VAR

IF Reset THEN
    Fault       := FALSE;
    FailToOpen  := FALSE;
    FailToClose := FALSE;
    LimitError  := FALSE;
END_IF

(* --- Manual memory ----------------------------------------------------- *)
IF AutoMode OR ManClose OR NOT Interlock THEN
    ManLatch := FALSE;
ELSIF ManOpen THEN
    ManLatch := TRUE;
END_IF

(* --- Command ----------------------------------------------------------- *)
IF Fault THEN
    OpenCmd := SafeOpen AND Interlock;
ELSIF AutoMode THEN
    OpenCmd := AutoOpenCmd AND Interlock;
ELSE
    OpenCmd := ManLatch AND Interlock;
END_IF

(* --- Position status --------------------------------------------------- *)
IsOpen     := ZSO AND NOT ZSC;
IsClosed   := ZSC AND NOT ZSO;
Travelling := (OpenCmd AND NOT IsOpen) OR (NOT OpenCmd AND NOT IsClosed);

(* --- Supervision ------------------------------------------------------- *)
tonTravel(IN := Travelling AND NOT Fault, PT := TravelTime);

IF tonTravel.Q THEN
    IF OpenCmd THEN
        FailToOpen := TRUE;
    ELSE
        FailToClose := TRUE;
    END_IF
    Fault := TRUE;
END_IF

IF ZSO AND ZSC THEN
    LimitError := TRUE;
    Fault      := TRUE;
END_IF

END_FUNCTION_BLOCK
