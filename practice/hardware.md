# Hardware

Circuits, boards, enclosures and the firmware inside them. Ordering and power can't be reverted, so
hardware moves through four stops. Each one is James's decision, recorded in a
[review](../templates/hardware-review.md).

| Stop | Question | Allowed next |
| --- | --- | --- |
| **Order** | Is this exact design buildable, and does it fit? | Make this quantity |
| **Power** | Is the part in hand the one that was reviewed, and is the first power-up bounded? | Power this sample, in the written setup |
| **Qualify** | Does it meet its limits, measured, in every supported setup? | Claim what was measured |
| **Produce** | Can someone else build and test it the same way? | Make this revision in quantity |

An open hazard, a failed limit or a missing result stops the work. After a change, go back to the first
stop it affects. Agents may design, calculate, export and check. They never order parts or authorize
power.

## Every design

- One list names the exact revision of every file, part and firmware image in the build.
- One document describes each connection between two parts: shape, pins, voltage, current, signal, and
  which way it mates. Both sides are built from it.
- List what could hurt someone or start a fire, and what prevents it, before ordering anything.
- Numbers have units, a source and a tolerance. A calculation is a guess until it is measured.
- Editable sources are in Git. Files sent to a maker are exported from a tagged revision.

## Electrical

- Budget every supply from source to load: worst case input, load, temperature and startup. Include
  cables, connectors and shared paths.
- Decide the safe state for each likely failure: short, open, reversed, unplugged, stuck software.
- Check each part against its limits at the worst corner, with margin written down.
- Plan grounds, noise and measurement points before layout.
- First power uses a current limit, known voltages to expect, and a reason to stop. Never defeat the
  protective earth. Never clip a grounded probe to a driven output.
- Mains and lithium batteries need a qualified person's review. This page doesn't replace one.

## Boards

- Check every new part against its real package and its mating part, not just the drawing.
- Take design rules from the chosen maker's current limits.
- Route power, return and signal together. Leave test points, and room for a probe.
- Zero unexplained ERC and DRC errors, and the board matches the schematic:

```bash
kicad-cli sch erc --severity-all --exit-code-violations board.kicad_sch
kicad-cli pcb drc --schematic-parity --severity-all --exit-code-violations board.kicad_pcb
```

- Open the exported files in a different viewer before ordering. Check the outline, layers, drills, part
  numbers, and the rotation of one asymmetric part per side.
- Mark the revision on the board. Inspect what arrives before connecting anything.

## Enclosures and controls

- One master drawing sets the dimensions the whole family shares. Reuse the same knobs, openings and
  labels.
- Add up worst-case tolerances for every fit that matters, from one common reference.
- Design for the real process: bend radius, print direction, coating thickness, tool access.
- Say what a control should feel like in numbers, such as torque, travel and force.
- Plan how it goes together, stays cool and comes apart for repair.
- Test the fit with a cheap sample before ordering the good one.

## Firmware

- It follows the [C and C++ page](../code/cpp.md), and it reports its version and the board revision.
- A watchdog, a safe state at reset, and a way to recover from a failed update.
- Updates are signed. Debug access is closed or documented on anything that leaves the bench.
- Test on the real board, power loss during an update included.
