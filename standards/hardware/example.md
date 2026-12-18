# Worked review of a removable sensor card

This fictional review shows how to record a hold. All values are illustrative.
The card slides into a printed carrier. A host powers it through a passive
interposer. The requested action is to order three unpowered prototype assemblies.

## Identify the build

The build manifest includes the source commit and hashes of the card A3,
interposer B1, carrier D2, population option S, drawings, printer profile and
supplier stack. It lists host revision H2, firmware F4, the test fixture and
the exact standards revision. Exclude the review itself. In the
[interface record](../../templates/hardware/interface.md), mark both mating
views, the movement axis and the contact that supplies the return.

## Check the margins

| Record | Predeclared criterion | Analysis | Result |
| --- | --- | --- | --- |
| P-04 | At least 4.50 V at the card at the stated steady load | Source minimum 4.75 V. Shared loop 0.12 Ω at 0.80 A. Branch loop 0.20 Ω at 0.30 A. Reserve 0.12 V for other drops. | 4.75 − 0.096 − 0.060 − 0.12 = 4.474 V. Short by 26 mV. |
| M-08 | At least 0.15 mm free clearance across the slot | Slot 2.00 ± 0.10 mm. Rib 1.65 ± 0.10 mm. Bow consumes another 0.10 mm. | 1.90 − 1.75 − 0.10 = 0.05 mm. Short by 0.10 mm. |
| T-02 | No unexpected nets or rule violations | Reviewed schematic comparison, board checks and exclusions for A3 | Acceptable for this check only. |

The electrical loss budget includes both conductors in each loop. Startup is
a separate case. The mechanical limit concerns total clearance across the slot.
A per-side requirement would need a centering constraint.

## Record the decision

Fill the complete [review](../../templates/hardware/review.md). This excerpt
shows three of the rows. Keep the rest in the copied record.

| Requirement | Through | Check | State | Record |
| --- | --- | --- | --- | --- |
| K22-PCB-06 | Prototype | ERC, DRC and parity | Evidence | T-02 |
| K22-EE-02 | Prototype | Rail budgets | Blocked | P-04 |
| K22-ID-03 | Prototype | Tolerance limits | Blocked | M-08 |

**Hold the card order.** The electrical owner revisits loop losses and startup.
The mechanical owner revises the slot and proves retention at both extremes.
A separate record could authorize only an unpowered fit coupon. Neither a clean
board report nor a coupon result authorizes power.

When the design changes, regenerate the manifest and compare the affected paths,
assemblies and tests. Open a new review, carry forward only evidence with recorded
applicability, and repeat the affected checks. Review the as-built article at the
next stage.
