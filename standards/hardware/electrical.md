# Electrical engineering

Use the [hardware review](README.md) for standalone units, supplied accessories and
each permitted combination. Set product limits before test. A calculation describes
an assumption until it is checked against a measured sample.

## Prototype

**K22-EE-01 (SHOULD)** Specify every port, power domain and operating state at the system boundary.
*Why:* One connector can expose two supplies, active drivers or a voltage on an unpowered input.
*Verified by:* A [port record](../../templates/hardware/interface.md) for each mate shows pin numbering, voltage range, direction, current, reference, impedance, termination and default state. Review insertion sequence, vacant slots, common returns, ground offsets, reversed or shifted plugs, external power plus bus power, disconnected hosts and supported hardware revisions. Keep mating unpowered until live insertion and removal are qualified.

**K22-EE-02 (SHOULD)** Budget every rail from source to load across line, load, temperature and startup corners.
*Why:* A continuous source rating alone cannot predict a brownout at the far connector.
*Verified by:* A [power worksheet](#power-worksheet) includes minimum and maximum input, per-mode concurrency, peak duration and repetition, converter losses, transient limits, end-to-end drop and reserve. Check forward and return paths, contact derating, connector grouping, bypass and bulk capacitance, discharge and source response.

**K22-EE-03 (SHOULD)** Bound fault energy and specify the safe state for each credible failure.
*Why:* A current-limited source can leave a fault energized below the clearing current of a fuse.
*Verified by:* For each open, short, overload, reversed source, hot component, lost reference, backfeed, stalled controller and failed protection element, record the worst stress, duration, interrupt rating, coordination, thermal limit, response and recovery. Check protective device curves against the actual source and weakest conductor. Document isolation, creepage, clearance, bonding and accessible energy decisions for the environment.

**K22-EE-04 (SHOULD)** Review component margins, startup, shutdown and recovery at worst case.
*Why:* Nominal ratings hide tolerance, aging, ripple and sequencing failures.
*Verified by:* A component stress table cites manufacturer limits and derating for voltage, current, dissipation, safe operating area and temperature. Review DC operating points, loop stability, clock and reset order, brownout, high-impedance pins, output mute, watchdog, update interruption and discharge. Confirm outputs remain safe before firmware runs and on loss of control.

**K22-EE-05 (SHOULD)** Define the signal chain, interference paths and measurement limits before layout.
*Why:* A second receiver, switching converter or external shield can change the original circuit.
*Verified by:* Calculate range, headroom, loading for all simultaneous receivers, bandwidth, noise, timing, common-mode limits and error budgets. Review ground and shield bonds, return paths, cable lengths, filtering and transient protection against the board and enclosure. Identify differential, bridge-driven and single-ended outputs explicitly.

**K22-EE-06 (SHOULD)** Define the trust boundary for programmable devices and external interfaces.
*Why:* An exposed test pad or a replacement module can bypass the normal update path.
*Verified by:* The [threat model](../../policies/sdlc.md) covers debug, provisioning, boot, update, physical ports, service and recovery. Record who can change each state, image authenticity checks, hardware compatibility, anti-rollback policy, safe recovery and protection of device credentials. Link firmware source and dependency inventory without recording keys.
*Maps to:* OSPS-SA-02.01 (supporting evidence for firmware interfaces), SSDF PW.1.

## Power

**K22-EE-10 (SHOULD)** Prepare a bounded first-power procedure and check the test equipment before energizing a sample.
*Why:* A grounded probe, reversed connector or real user load can turn a wiring mistake into injury or damage.
*Verified by:* A competent operator reviews the unpowered inspection, source isolation, voltage and current limits, fusing, rated probes, common-mode limits, dummy loads, safe disconnect and discharge check. List the expected current, rail order, output DC, temperature and abort limits with units and time for each step. Plan one stage at a time with a safe stop on any deviation.

Keep protective earth intact. See [Tektronix on floating measurements](https://www.tek.com/en/documents/technical-brief/floating-oscilloscope-measurements-and-operator-protection). For a bridge-driven output treat both terminals as
driven. Use a suitable differential measurement and independent loads. Never
join channel returns or connect a grounded scope clip to a driven terminal.
Use specialist procedures for hazardous energy. This review does not provide a
mains or battery commissioning procedure.

## Qualification

**K22-EE-20 (SHOULD)** Verify the power budget, protection behavior and thermal limits in the assembled system.
*Why:* The cover, neighboring units and supply current limit all change the result.
*Verified by:* Capture startup, sequencing, shutdown, restarts, rail minima and ripple at source and farthest load. Compare current and temperature over time against limits in the worst supported orientation, enclosure, ambient and load until stable. A competent reviewer approves any fault testing and records safe simulations or laboratory evidence where physical fault injection is hazardous.

**K22-EE-21 (SHOULD)** Measure end-to-end performance and compatibility with all relevant ports active.
*Why:* An isolated module can pass while a complete installation injects noise, clips or loses synchronization.
*Verified by:* Retain the calibrated fixture baseline, raw traces and limits for the [signal tests](#signal-tests). Include mixed versions, wrong accessories, recovery, maximum fan-out, cable and dock configurations, applicable emissions, immunity and ESD results. Record the specific scope of pre-compliance and formal laboratory testing.

## Production

**K22-EE-30 (SHOULD)** Translate qualification results into controlled electrical screening and service tests.
*Why:* Factory substitutions, programming errors and calibration drift can escape a functional demonstration.
*Verified by:* A validated fixture detects known faults using safe loads. Record per-unit limits, test sequence, firmware identity, provisioning state, calibration traceability, permitted retries, reject handling and safe post-repair checks. Demonstrate recovery with representative hardware and retain results by serial or lot.

## Power worksheet

Use one row per path and mode, including common segments upstream of branch points.
Use watts across conversions and amperes within a rail. Check the time overlap
of inrush and demand against the source's dynamic response.

| Quantity | Calculation and check |
| --- | --- |
| Source demand | Sum output watts divided by each path's minimum efficiency, plus losses and quiescent demand not already counted. Avoid counting cascaded converters twice. |
| Shared segment | Sum simultaneous downstream currents at the same voltage. Include both conductors and all contacts in the loop resistance at temperature. |
| Load minimum | Subtract each segment's `I × R`, worst series drops and transient allowance from the guaranteed source minimum. Compare to the load minimum. Check maximum voltage separately at light load. |
| Heat and margin | For resistive losses use `I_rms² × R`. Compare actual duty cycle and temperature to derated limits. Show the allowable value, worst estimate, measured value and remaining margin. |

## Signal tests

For digital links record logic margins, clock error, termination, timing, error rate,
duration and recovery after interruption. For sensors and meters include range,
linearity, calibration, channel matching, clipping, latency and response to steps.

For audio specify source impedance, gain, level, load, channels driven, sample
rate, bandwidth, weighting, duration and clipping criterion. Measure frequency
response, noise, THD+N versus level and frequency, crosstalk, DC offset, output
impedance, both-channel output and startup, mute and removal transients. Report
continuous and peak ratings separately. For a resistive dummy load use
`P = Vrms² / R` per channel. Keep listeners and user equipment disconnected during
bring-up. Establish safe output limits before any listening assessment.

See [TI's audio amplifier measurement guide](https://www.ti.com/lit/an/sloa068a/sloa068a.pdf)
for fixture design. For audio, video and ICT equipment, consider the energy and
safeguard framework of [IEC 62368-1](https://webstore.iec.ch/en/publication/69308)
when determining the applicable product standard and market edition.
