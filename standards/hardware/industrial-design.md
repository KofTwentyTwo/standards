# Industrial design

Use the [hardware review](README.md) for families, individual products and
accessories. Keep one product-specific drawing and part library as the authority
for fit, appearance and feel. Inspect physical samples under defined conditions.

## Prototype

**K22-ID-01 (SHOULD)** Define one dimensioned family drawing with explicit datums, views and installation envelopes.
*Why:* Parts can fit independently yet collide or look misaligned in a row.
*Verified by:* Front, rear, plan and section views show units, viewing direction, origin, handedness, mounting planes, allowed widths, installed pitch, gaps, fasteners, projections, feet, cables and service space. Distinguish pitch from body size and cut length from installed depth. Reconcile CAD, drawings, configurators and illustrations at one revision.

**K22-ID-02 (SHOULD)** Reuse controlled components for repeated controls, openings, labels and branding.
*Why:* A small change to a dial edge, button height or display border is conspicuous beside the original.
*Verified by:* A parts register gives a common ID, revision, material, finish, supplier or source model and mating detail for each recurring control, lens, jack, screw and cover. Compare a family overlay at full scale. Check active area, bezel, reveal, optical center, legend baseline, index direction, radii and logo placement against common datums. Review intentional variants as new part revisions across all affected units.

**K22-ID-03 (SHOULD)** Close the worst-case tolerance chain for every critical fit, alignment and clearance.
*Why:* A positive nominal gap can disappear after coating, shrinkage, heat or installation.
*Verified by:* A signed stack calculation in the [interface record](../../templates/hardware/interface.md) identifies each contributing dimension, direction, drawing tolerance, process and inspection method. Include shape, position, warp, thermal expansion, fastener float, movement and assembly error. Compare both extremes to functional limits. Justify any statistical method with production data.

**K22-ID-04 (SHOULD)** Design every part for its specified stock, process, finish and inspection method.
*Why:* A catalog size or smooth render can hide machining, post-processing and assembly costs.
*Verified by:* Review supplier drawings, orderable codes, cut operations, surface protection, joints, fastener engagement, tooling, yield, cost and the [process checks](#process-checks). Identify purchased, modified and custom parts separately. Specify material, color, texture, gloss, grain, marking, wear zones and permitted blemishes on visible surfaces.

**K22-ID-05 (SHOULD)** Specify measurable human interaction, readability and handling limits before choosing parts.
*Why:* Matching outlines alone cannot reproduce the same tactile response.
*Verified by:* A [control specification](#control-specification) pairs limits with test fixtures, environments, sample sizes and acceptance methods. Check reach, finger and plug clearance, seated viewing angles, text, contrast, glare, tactile identification, feedback independent of color, accidental operation and accessible edges.

**K22-ID-06 (SHOULD)** Design the support, insertion sequence, cooling and service path together.
*Why:* A connector or PCB can become an unintended load path during installation or transport.
*Verified by:* An exploded view and motion check show support loads, positive retention, strain relief, lead bends, ventilation, orientation, fastener access, anti-tip stability and safe disassembly. Check single, stacked, side-by-side and rack options claimed for the product. Include partially populated frames, blanking panels, rear covers and the removal of a middle unit.

## Power

**K22-ID-10 (SHOULD)** Inspect an unpowered physical assembly in the intended first-power configuration.
*Why:* A loose fastener or clipped wire can create an electrical fault as the cover closes.
*Verified by:* Inspect actual mounting points, insulators, board supports, connector engagement, finger and tool access, retained hardware, strain relief, airflow, guards and access to the disconnect. Log any open-bench differences and compensating safeguards. Repeat on closing the enclosure.

## Qualification

**K22-ID-20 (SHOULD)** Qualify fit and interaction on representative physical builds, including worn samples.
*Why:* Print orientation, finish and material aging affect motion, retention and appearance.
*Verified by:* Measure the same features before and after documented cycles, cleaning, temperature, humidity and handling. Include control force or torque curves, radial and axial play, visible gaps, optical alignment, retention, cable pulls, panel flex, stability, service operations, vibration and transport tests appropriate to use. Run the [thermal tests](electrical.md#qualification) with covers fitted.

**K22-ID-21 (SHOULD)** Approve a physical family reference and compare all variants against it.
*Why:* Screen images and individual swatches obscure adjacent mismatches.
*Verified by:* Retain identified samples or measured finish standards and dated inspection records. Define light source, viewing angle and distance, surface zones, illumination levels, color and gloss tolerances, tactile ranges and reject examples. Inspect side by side with screens on and off, covers installed and labels legible in service.

## Production

**K22-ID-30 (SHOULD)** Control first articles, assembly instructions, packaging and field replacement by revision.
*Why:* A seemingly interchangeable replacement can block ventilation or alter electrical isolation.
*Verified by:* A second assembler follows the illustrated sequence with specified tools, torque limits, adhesives and cure times. Inspect production gauges, datum measurements, packaging protection, identification and service parts. Demonstrate safe replacement, reassembly, functional retest and separation of materials at end of life.

## Process checks

| Process | Evidence to obtain before relying on the geometry |
| --- | --- |
| Extrusion or folded shell | Supplier section and tolerance revision, slot spacing, twist, bow, cut squareness, burr removal, coating allowance, thread depth, mating fastener and sample gauge at both ends |
| Printed carrier, cap or panel | Material grade and lot, machine and profile, orientation, layers, shrinkage, support removal, flatness, heat and creep limits, insert pullout, thin-feature and sliding-fit coupons |
| Display and window | Active image, mask, viewing cone, adhesive thickness, light leaks and cable-fold envelope at tolerance extremes |
| Rear dock or bridge | Mating direction and travel, floating alignment, contact wipe, independent supports, removal force, mis-key prevention and the full swept volume under a retained cover |
| Rack or furniture | Actual carrier, rails, ears, hole pattern, fastener heads, shelf thickness, neighboring units, cable exit, vent paths, load and deflection |

For a clearance, start with the smallest usable opening and subtract the largest
occupied envelope and worst relative displacement. Check the largest clearance
against allowed looseness too. Use a common datum to avoid counting the same
error twice. Mark radial and diametral dimensions explicitly.

## Control specification

| Part | Example features to limit | Method |
| --- | --- | --- |
| Rotary control | Diameter, projection, edge profile, start and running torque, detents, end stops, backlash, runout | Torque versus angle at stated speed, indicator and side-load fixture |
| Push button | Cap height, free gap, pretravel, operating and return force, hysteresis, bottoming, noise | Force versus travel at center and off-axis, repeated actuation |
| Plug or jack | Panel thickness, recess, nut seating, barrel clearance, full insertion, retention and side load | Actual mating plugs, depth gauge, pull fixture and contact check |
| Display or meter | Visible bounds, needle or pixel zero, brightness, alignment, parallax and dimming | Datum overlay, controlled lighting and viewing positions |

Set the numerical limits in the product drawing. Identify the chosen drawing
convention, for example [ASME Y14.5](https://www.asme.org/codes-standards/find-codes-standards/y14-5-dimensioning-tolerancing).
For a claimed 19-inch installation, check the relevant
[IEC 60297 mechanical interface](https://webstore.iec.ch/en/publication/1283)
and the actual rack hardware.
