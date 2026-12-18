# Hardware review

Copy this file for a single build. Keep the original in the pinned standards
checkout. Use the same byte-for-byte manifest for the build and review.
Enter its lowercase SHA-256 below, replacing the dash. Keep the index in order.
The editable columns are State and Record. Use a stable evidence locator in
Record. Use plain text without vertical bars or line breaks inside cells.

## Scope

- Product, build ID, revision, quantity and owner
- Standards release or review commit and product source revision
- Manifest path, variants, lot or sample IDs and intended operation
- Supported combinations, excluded uses and unresolved risks
- Previous review, changes, affected rows and retest rationale
- Interface records, test plans, safety review and applicable exception IDs

Manifest SHA-256 = -

## Review index

| Requirement | Through | Check | State | Record |
| --- | --- | --- | --- | --- |
| K22-HW-01 | Prototype | Build identity and limits | Open | - |
| K22-HW-02 | Prototype | Mating interfaces | Open | - |
| K22-HW-03 | Prototype | Hazards and obligations | Open | - |
| K22-PCB-01 | Prototype | Editable sources | Open | - |
| K22-PCB-02 | Prototype | Parts and footprints | Open | - |
| K22-PCB-03 | Prototype | Stack and design rules | Open | - |
| K22-PCB-04 | Prototype | Current and signal paths | Open | - |
| K22-PCB-05 | Prototype | Fit and test access | Open | - |
| K22-PCB-06 | Prototype | ERC, DRC and parity | Open | - |
| K22-PCB-07 | Prototype | Supplier handoff | Open | - |
| K22-EE-01 | Prototype | Port states | Open | - |
| K22-EE-02 | Prototype | Rail budgets | Open | - |
| K22-EE-03 | Prototype | Fault protection | Open | - |
| K22-EE-04 | Prototype | Stress and sequencing | Open | - |
| K22-EE-05 | Prototype | Signal and interference budget | Open | - |
| K22-EE-06 | Prototype | Firmware trust boundary | Open | - |
| K22-ID-01 | Prototype | Family datums | Open | - |
| K22-ID-02 | Prototype | Shared parts and alignment | Open | - |
| K22-ID-03 | Prototype | Tolerance limits | Open | - |
| K22-ID-04 | Prototype | Stock and process | Open | - |
| K22-ID-05 | Prototype | Control feel and readability | Open | - |
| K22-ID-06 | Prototype | Support and service path | Open | - |
| K22-HW-10 | Power | As-built sample | Open | - |
| K22-PCB-10 | Power | Unpowered board inspection | Open | - |
| K22-EE-10 | Power | First-power setup | Open | - |
| K22-ID-10 | Power | Mechanical inspection | Open | - |
| K22-HW-20 | Qualification | Measured test matrix | Open | - |
| K22-PCB-20 | Qualification | As-built performance | Open | - |
| K22-EE-20 | Qualification | Power, faults and thermal | Open | - |
| K22-EE-21 | Qualification | Signal and compatibility | Open | - |
| K22-ID-20 | Qualification | Fit, wear and interaction | Open | - |
| K22-ID-21 | Qualification | Approved family sample | Open | - |
| K22-HW-30 | Production | Lot and change control | Open | - |
| K22-HW-31 | Production | Rebuild and publication | Open | - |
| K22-PCB-30 | Production | Fabrication and assembly acceptance | Open | - |
| K22-EE-30 | Production | Electrical screening | Open | - |
| K22-ID-30 | Production | Assembly, packaging and service | Open | - |

Use `Open` for work remaining and `Blocked` for failed or stale evidence.
Use `Evidence` with the record locator after review. Use `NA` for an absent
feature or `Departure` for a reasoned deviation from a recommendation. Both
use `ID - reason` and need human review. Never use them to dispose of a
failed safety limit or waive an existing mandatory requirement.

## Evidence register

Repeat for each test, inspection or decision. Keep detailed evidence in a stable
location under the record ID. Include the applicable requirement IDs, owner,
reviewer, date, build revision, sample and configuration.

| Record ID | Method, conditions, instrument, calibration | Acceptance limit, units and decision rule | Actual result, uncertainty and raw data | Disposition, owner and follow-up |
| --- | --- | --- | --- | --- |
| Pending | Pending | Pending | Pending | Open |

## Decision log

Each decision applies to one action and a specific manifest hash. Record who
made it, when, and why. Append a new decision after a change. Preserve the old
record. An automated check cannot approve the build.

| Stage | Hold or authorized action, quantity and conditions | Manifest hash | Human reviewer and date | Open items, owner and next check |
| --- | --- | --- | --- | --- |
| Prototype | Hold | Pending | Pending | Pending |
| Power | Hold | Pending | Pending | Pending |
| Qualification | Hold | Pending | Pending | Pending |
| Production | Hold | Pending | Pending | Pending |
