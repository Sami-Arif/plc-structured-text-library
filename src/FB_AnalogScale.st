(*
    FB_AnalogScale
    ---------------------------------------------------------------------------
    Scales a raw analog input (4-20 mA card counts) to engineering units,
    with sensor-fault detection and HH / H / L / LL alarms with hysteresis.

    Typical raw ranges:
      Siemens S7-1200/1500 : 0 .. 27648   (4-20 mA -> 0 .. 27648)
      Allen-Bradley 1756   : configured in the module (often 4.0 .. 20.0 mA)
    Set RawMin / RawMax to suit the card.

    Language : IEC 61131-3 Structured Text
    Author   : Sami Arif
    License  : MIT
*)
FUNCTION_BLOCK FB_AnalogScale
VAR_INPUT
    RawValue      : REAL;            (* Raw input from the analog card *)
    RawMin        : REAL := 0.0;     (* Raw value at 4 mA *)
    RawMax        : REAL := 27648.0; (* Raw value at 20 mA *)
    EuMin         : REAL := 0.0;     (* Engineering value at 4 mA *)
    EuMax         : REAL := 100.0;   (* Engineering value at 20 mA *)
    HHLimit       : REAL := 95.0;
    HLimit        : REAL := 85.0;
    LLimit        : REAL := 15.0;
    LLLimit       : REAL := 5.0;
    Hysteresis    : REAL := 1.0;     (* In engineering units *)
    FaultMargin   : REAL := 0.05;    (* Fraction of raw span outside range = sensor fault *)
END_VAR
VAR_OUTPUT
    Value         : REAL;            (* Scaled value, clamped to EuMin..EuMax *)
    SensorFault   : BOOL;            (* Wire break / over-range *)
    AlarmHH       : BOOL;
    AlarmH        : BOOL;
    AlarmL        : BOOL;
    AlarmLL       : BOOL;
END_VAR
VAR
    Span          : REAL;
END_VAR

Span := RawMax - RawMin;

IF Span <= 0.0 THEN
    (* Invalid configuration *)
    SensorFault := TRUE;
    Value       := EuMin;
ELSE
    SensorFault := (RawValue < RawMin - Span * FaultMargin)
                OR (RawValue > RawMax + Span * FaultMargin);

    Value := EuMin + (RawValue - RawMin) * (EuMax - EuMin) / Span;

    IF Value < EuMin THEN
        Value := EuMin;
    ELSIF Value > EuMax THEN
        Value := EuMax;
    END_IF
END_IF

(* --- Alarms with hysteresis (suppressed on sensor fault) -------------- *)
IF SensorFault THEN
    AlarmHH := FALSE;
    AlarmH  := FALSE;
    AlarmL  := FALSE;
    AlarmLL := FALSE;
ELSE
    IF Value >= HHLimit THEN AlarmHH := TRUE; ELSIF Value < HHLimit - Hysteresis THEN AlarmHH := FALSE; END_IF
    IF Value >= HLimit  THEN AlarmH  := TRUE; ELSIF Value < HLimit  - Hysteresis THEN AlarmH  := FALSE; END_IF
    IF Value <= LLimit  THEN AlarmL  := TRUE; ELSIF Value > LLimit  + Hysteresis THEN AlarmL  := FALSE; END_IF
    IF Value <= LLLimit THEN AlarmLL := TRUE; ELSIF Value > LLLimit + Hysteresis THEN AlarmLL := FALSE; END_IF
END_IF

END_FUNCTION_BLOCK
