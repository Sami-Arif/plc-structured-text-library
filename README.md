# PLC Structured Text Library (IEC 61131-3)

Reusable, vendor-neutral **Structured Text** function blocks for everyday industrial automation work – motors, valves, analog inputs and duty/standby pumps.

Written in plain IEC 61131-3 ST so they can be used in **CODESYS-based PLCs** and adapted easily to **Siemens TIA Portal (SCL)**, **Rockwell Studio 5000 (ST routines / AOIs)** and **Schneider EcoStruxure Control Expert**.

| Block | Purpose |
|---|---|
| [`FB_MotorControl`](src/FB_MotorControl.st) | Auto/Manual motor control with interlock, run-feedback supervision, fail-to-start / fail-to-stop and trip faults |
| [`FB_ValveControl`](src/FB_ValveControl.st) | On/off valve with open/closed limit switches, travel-time supervision and safe position on fault |
| [`FB_AnalogScale`](src/FB_AnalogScale.st) | 4–20 mA scaling to engineering units, sensor-fault detection, HH/H/L/LL alarms with hysteresis |
| [`FB_PumpDutyStandby`](src/FB_PumpDutyStandby.st) | Two-pump duty/standby with run-hour based alternation and automatic changeover |

## Example – two-pump station

See [`examples/PRG_PumpStation.st`](examples/PRG_PumpStation.st): tank level from a 4–20 mA transmitter, start/stop on level, duty/standby selection and two motor blocks.

```iecst
(* Level transmitter *)
fbLevel(RawValue := INT_TO_REAL(LT101_Raw), EuMin := 0.0, EuMax := 5.0,
        HHLimit := 4.6, HLimit := 4.2, LLimit := 0.8, LLLimit := 0.4);

(* Pump demand on level with start/stop setpoints *)
IF fbLevel.Value >= StartLevel THEN Demand := TRUE;
ELSIF fbLevel.Value <= StopLevel OR fbLevel.AlarmLL THEN Demand := FALSE;
END_IF

fbDuty(Demand := Demand,
       P1Available := P101_Auto AND NOT fbP101.Fault,
       P2Available := P102_Auto AND NOT fbP102.Fault,
       P1Running := fbP101.Running, P2Running := fbP102.Running);

fbP101(AutoMode := P101_Auto, AutoRunCmd := fbDuty.P1Cmd,
       Interlock := NOT fbLevel.AlarmLL, RunFeedback := P101_RunFb,
       TripFeedback := P101_Trip, Reset := FaultReset);
```

## Porting notes

- **Siemens TIA Portal (SCL):** create an FB, paste the VAR sections into the block interface and the body into the code area. Use `IEC_TIMER` / `TON_TIME` multi-instances for the timers. Raw analog range for S7-1200/1500 is `0 .. 27648`.
- **Rockwell Studio 5000:** best implemented as an Add-On Instruction with an ST routine; replace `TON` with the `TONR` instruction or a `TIMER` tag.
- **Schneider Control Expert:** DFB with ST section; the code compiles with minimal changes.

## Safety note

These blocks are building blocks for **control** logic. They are **not** a replacement for safety-rated functions (E-stop, SIL-rated interlocks), which must be implemented in hardware or certified safety PLCs.

## Author

**Sami Arif** – Automation Engineer (PLC · HMI · SCADA)
[LinkedIn](https://www.linkedin.com/in/samiarif) · [Fiverr](https://www.fiverr.com/sami_ra260202) · [Upwork](https://www.upwork.com/freelancers/~019752e94b514f4c51)

Need custom PLC logic, an HMI/SCADA application or a migration? Get in touch.

## License

[MIT](LICENSE)
