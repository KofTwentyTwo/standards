# Printed circuit board design

Apply the [hardware review](README.md) to every board, including passive bridges,
flex circuits, interposers and front panels with electronics. A PCB revision
identifies the bare board. A separate assembly revision and variant identify what
was fitted. Keep those identities visible during test and service.

## Prototype

**K22-PCB-01 (SHOULD)** Capture the circuit in editable, reproducible schematic and layout sources.
*Why:* An export cannot explain which generator, library or option produced it.
*Verified by:* A clean checkout opens or regenerates the same design with pinned tools, project settings, symbols, footprints, models and generator inputs. Identify the authoritative source for generated files. Compare connectivity, dimensions and outputs after normalizing documented volatile fields.

**K22-PCB-02 (SHOULD)** Check every new or changed part against its actual package and mating hardware.
*Why:* A plausible 3D body can hide a swapped pin, wrong land pattern or mirrored connector.
*Verified by:* Annotated manufacturer drawing and pin-to-pad review, including polarity, exposed pads, hole and slot finish, mask and paste, courtyard, insertion side, pin 1 and mating view. Overlay a 1:1 print or sample for critical connectors and controls. Check fitted and omitted options.

**K22-PCB-03 (SHOULD)** Derive the stack and design rules from a dated supplier process and electrical constraints.
*Why:* A routing default may exceed the purchased process or the board's electrical limits.
*Verified by:* Review the supplier, stack revision, materials, finished thickness and copper, drill aspect ratio, annular ring, registration, mask web, edge setbacks, rout radius and panel constraints. Compare minimums with the CAD rules and record margin. Specify impedance, tolerances, coupons and flex bend limits where applicable.

**K22-PCB-04 (SHOULD)** Review power, return and signal paths together before freezing the layout.
*Why:* A short trace can still have a long return path or a hot bottleneck.
*Verified by:* Marked layers show switching loops, bypass placement, reference continuity across transitions, return vias, sensitive nodes, shielding, ESD paths and isolation boundaries. Check differential spacing, skew and termination where required. Trace worst current through pads, necks, thermal reliefs, vias and connectors against the [electrical budget](electrical.md), including temperature rise and voltage drop.

**K22-PCB-05 (SHOULD)** Prove the board fits, can be assembled and can be tested in its actual fixture.
*Why:* The static PCB outline misses the motion of a plug, tool or assembly.
*Verified by:* Exchange a dimensioned outline and populated model with [industrial design](industrial-design.md). Check shared datums, board edges, holes, both faces, solder tails, fasteners, connector sweep, insertion and rework. Map accessible power, return, reset, programming and signal test points to nets, probe size, fiducials, keepouts and fixture support.

**K22-PCB-06 (SHOULD)** Run electrical rules, layout rules and schematic-to-board comparison on the exact design sent for review.
*Why:* A clean layout check can miss a stale schematic or a disabled rule.
*Verified by:* Retain tool versions, commands, active rules, reports and the reviewed input revision. Resolve errors, opens and unintended differences. Record each warning, exclusion, disabled check or deliberate net tie with scope, reason, reviewer and compensating inspection. Repeat after refill and final edits.

**K22-PCB-07 (SHOULD)** Inspect the exact supplier handoff independently of the design editor before ordering.
*Why:* A valid board can still be fabricated with a mirrored layer or populated at the wrong rotation.
*Verified by:* Reopen the [fabrication and assembly data](#handoff-inspection) in an independent viewer. Compare netlist, stack, holes, scale, origin, rotations, polarity and variant against sources and supplier preview. Record file hashes, viewer, disposition of supplier questions and the bounded order quantity.

## Power

**K22-PCB-10 (SHOULD)** Inspect the received article before connecting an energy source.
*Why:* Fabrication and assembly defects appear after design rule checks.
*Verified by:* Match revision and lot to the inspected data. Record dimensions, plating and finish evidence, orientation, fitted values, bridges, joints, mounting isolation, connector alignment and continuity. Check expected resistance between rails, returns and chassis with the board unpowered. Investigate unexpected readings before first power.

## Qualification

**K22-PCB-20 (SHOULD)** Validate the as-built routing, thermal and mechanical assumptions with representative assemblies.
*Why:* Stack variation, enclosure contact and fixture loading change behavior.
*Verified by:* Compare supplier stack and coupon results with the order. Measure critical rail drops, hot spots, signal quality and interference in the closed assembly. Inspect flex, strain, solder and connector joints after the specified load and mating cycles. Record failures and repeat on the corrected revision.

## Production

**K22-PCB-30 (SHOULD)** Establish repeatable lot acceptance and change control for bare boards and populated variants.
*Why:* Batch changes can bypass a successful first article.
*Verified by:* Approved fabrication notes and assembly workmanship criteria, supplier electrical test results, first-article report, sampling rationale, inspection and fixture coverage, reference unit, defect limits and rework or reject records. Recheck alternates, panelization, stencil, process or factory changes before substitution.

## Handoff inspection

| Deliverable | Cross-check |
| --- | --- |
| Fabrication drawing, layer map, profile, copper, mask, legend and job data | Units, read side, closed outlines, cutouts, copper polarity, netlist and stack order |
| Plated and nonplated drill and route files, tool table | Finished sizes, slots, counts, registration with lands, mounting hardware and edge clearance |
| Assembly drawings, paste and stencil notes, build-specific parts list | Reference, quantity, manufacturer and orderable number, value, rating, package, approved alternate and do-not-populate status |
| Placement file, top and bottom drawings | Datum, units, side, rotation convention, origin versus centroid and a known asymmetric part on each populated face |
| Test and programming instructions | Test point map, fixture revision, expected readings, allowed load, failure handling and image identity |

Use an agreed exchange format such as Gerber with NC drill or an equivalent
intelligent format. Reconcile BOM, placements and drawings by reference designator.
Identify manual insertions and mechanical parts. Keep a supplier's corrected data
and its reviewed differences with the order record.

## Repeating the design checks

For a project pinned to [KiCad 9](https://docs.kicad.org/9.0/en/cli/cli.html),
run from the project directory in a disposable copy with matching libraries.
Refill zones and save before export. Replace the example filenames with the
project's names. Inspect exclusions and disabled checks separately.

```powershell
kicad-cli version
kicad-cli sch erc --severity-all --exit-code-violations --output erc.rpt board.kicad_sch
if($LASTEXITCODE -ne 0) { throw 'Review the ERC run' }
kicad-cli pcb drc --schematic-parity --severity-all --exit-code-violations --output drc.rpt board.kicad_pcb
if($LASTEXITCODE -ne 0) { throw 'Review the DRC and parity run' }
```

Select applicable editions and classes with the supplier. Useful scope references
include [IPC-2152 for conductor sizing](https://www.ipc.org/TOC/IPC-2152.pdf),
[IPC-6012 for rigid board performance](https://www.ipc.org/TOC/IPC-6012F-TOC.pdf),
[J-STD-001 for soldered assemblies](https://www.ipc.org/TOC/IPC-J-STD-001J_TOC.pdf)
and [IPC-A-610 for assembly acceptance](https://www.ipc.org/TOC/IPC-A-610J_TOC.pdf).
A reference here makes no class or certification claim.
