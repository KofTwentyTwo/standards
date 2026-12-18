# Hardware interface record

Copy once per interface revision. Give each end an assembly revision, drawing
and accountable reviewer. Use a separate row for every contact, including
shields, mechanical keys, reserved contacts and no-connect positions. Link
this record from both sides of the interface.

## Identity and mechanical fit

- Interface ID, revision, purpose, build variants and supported revision pairs
- Host, mate and cable or bridge part numbers, drawing revisions and supplier
- Units, front and rear views, pin 1, coordinate origins, datum transform and key
- Mating axis, engagement range, contact sequence, alignment and allowed float
- Fasteners, supports, force, torque, cycle life, bend radius and removal path
- Environmental range, insulation, grounding, service and hot-plug restrictions

| Fit feature and datum | Nominal and units | Contributors with signed limits | Worst minimum and maximum | Allowed range and source | Gauge, sample and result |
| --- | --- | --- | --- | --- | --- |
| Pending | Pending | Pending | Pending | Pending | Open |

## Pin and state contract

| A contact and net | B contact and net | Direction by mode and signal type | Reference or paired return | Normal and absolute limits | Unpowered, reset and fault state |
| --- | --- | --- | --- | --- | --- |
| Pending | Pending | Pending | Pending | Pending | Open |

Record timing, logic thresholds, line levels, impedance, termination, protection,
load limits, shield bonds and any required isolation. Identify the defined view
of each connector drawing. Check continuity using the real mating orientation.

| Combination and mode | Allowed sources and active drivers | Unused positions and inhibit behavior | Expected response or rejection | Test and disposition |
| --- | --- | --- | --- | --- |
| Standalone or externally powered | Pending | Pending | Pending | Open |
| Fully and partially populated | Pending | Pending | Pending | Open |
| Dual supply, missing return or one end off | Pending | Pending | Pending | Open |
| Misalignment, reversal or mixed revision | Pending | Pending | Pending | Open |

## Power budget and faults

| Rail, path and state | Source min/max and limits | Load, peak duration and concurrency | Losses and transient allowance | Delivered min/max, load limits and margin | Measured result |
| --- | --- | --- | --- | --- | --- |
| Pending | Pending | Pending | Pending | Pending | Open |

| Hazard and initiating fault | Worst stress and duration | Safeguard and safe state | Verification method and abort limit | Residual risk and owner |
| --- | --- | --- | --- | --- |
| Pending | Pending | Pending | Pending | Open |

## Verification and changes

Record drawings, CAD and netlist comparisons, supplier references, compatibility
matrix, sample IDs, evidence locators and remaining assumptions. For each revision
describe physical keying or safe rejection of incompatible versions, both ends'
reviewers, affected builds, transition plan and tests to repeat.
