# Hardware design reviews

Use this guide to decide what a specific build is ready for. Start with the
[review record](../../templates/hardware/review.md). One record covers a defined
assembly and its supported configurations. A trial part can have a much narrower
scope than the finished product.

| Discipline | Question | Design authority |
| --- | --- | --- |
| [Electrical engineering](electrical.md) | Can the circuit operate safely and meet the stated limits? | Schematic, interface specification, budgets and test plan |
| [PCB design](pcb.md) | Can a supplier build, inspect and test this exact circuit? | Board source, constraints and manufacturing data |
| [Industrial design](industrial-design.md) | Can people assemble, use, recognize and service it? | Product geometry, process limits and approved physical samples |

## Apply the profile

These are [SHOULD requirements](../../policies/README.md#requirement-language).
Apply them to boards, enclosures, fixtures and systems, including purchased modules
and kits. Record departures and their reasons at the change. A mechanical coupon
can exclude powered work. A passive interconnect still needs electrical review.
A purchased assembly still needs evidence for its use in the system.

Keep dimensions, part numbers, numerical limits, claimed performance and decisions
in the product repository. Pin the released standards version there. During review
of an unreleased proposal identify its exact revision separately. The existing
[tier rules](../../policies/README.md#scope), [exception process](../../policies/exceptions.md),
[security policy](../../policies/security-program.md) and
[AI policy](../../policies/ai-assisted-development.md) continue to apply.
Hardware review cannot waive a MUST, grant regulatory approval or authorize a release.

| Review through | Decision in scope | Evidence that stays out of scope |
| --- | --- | --- |
| Prototype | Order or make the named quantity for an unpowered trial | Electrical operation, production tooling |
| Power | Apply power to the inspected sample in the specified controlled setup | User loads, unsupervised use |
| Qualification | Accept the tested configurations within stated limits | Other suppliers, variants or lots |
| Production | Authorize a defined build, kit or manufacturing package | A different revision or a public software release |

Each review includes earlier rows. An unresolved hazard, failed limit or missing
applicable result keeps the affected decision on hold. A human names the allowed
next action, scope and conditions. Stop on an unexpected result and reopen the
affected rows. Carry evidence forward only after checking the change against
the original assumptions. See the [worked review](example.md).

## Prototype

**K22-HW-01 (SHOULD)** Identify the build, its requirements, owners and intended uses in a revisioned manifest.
*Why:* A board revision alone cannot identify the tested system.
*Verified by:* A reviewer traces an immutable source revision to schematic, board, populated variant, enclosure, process, fixture, firmware and configuration revisions. The manifest lists supported and excluded setups, markets, quantities, owners, applicable standards and numerical acceptance limits with units, rationale and test methods.

**K22-HW-02 (SHOULD)** Use one interface specification for both sides of every mechanical, power, signal and service connection.
*Why:* Two correct drawings can disagree about the viewing direction or which side supplies power.
*Verified by:* Joint review of the [interface record](../../templates/hardware/interface.md) against both drawings, mating part data and schematic nets. Include direct, docked, partially populated, reversed and unpowered states. Record expensive-to-reverse decisions in an [ADR](../../templates/adr.md) under K22-SDLC-02.

**K22-HW-03 (SHOULD)** Identify hazards, applicable obligations and safeguards before committing the design to fabrication.
*Why:* Accessible energy, heat, sharp edges and unintended motion depend on the complete installation.
*Verified by:* A competent reviewer assigns each hazard and foreseeable misuse a limit, safeguard, test, residual risk and stop condition. Record intended markets, applicable editions, safety, EMC, radio, material and labeling decisions, reviewer competence and any laboratory work needed. Escalate hazardous energy, mains and battery designs for specialist review before the relevant work.

## Power

**K22-HW-10 (SHOULD)** Reconcile the physical sample to the reviewed build and restrict first power to its documented setup.
*Why:* Rework and substitutions can defeat a safeguard that exists in the drawing.
*Verified by:* Sample or lot ID, visual and unpowered inspection results, actual parts, rework, firmware identity, approved fixture and operator, emergency shutdown and a signed decision for that sample. Reconcile any mismatch before use.

## Qualification

**K22-HW-20 (SHOULD)** Retain reproducible measurements for every supported configuration and performance claim.
*Why:* A single reading rarely establishes worst-case behavior or manufacturing variation.
*Verified by:* A test matrix links each predeclared limit to sample and lot selection, coverage rationale, environment, fixture and instrument settings, calibration, uncertainty, raw readings and disposition. State the decision rule near a limit. Label analysis, simulation, prototype measurement and production test separately.

## Production

**K22-HW-30 (SHOULD)** Release one traceable manufacturing package and define when to stop, quarantine or requalify a build.
*Why:* An alternate part, build script or process change can silently invalidate earlier tests.
*Verified by:* A second build from the reviewed sources, a hashed file list, approved variant and suppliers, incoming and end-of-line checks, serialization or lot history, reject handling, service instructions and change impact review. Route field safety and security reports to named owners. Record recovery or withdrawal steps for affected units.

**K22-HW-31 (SHOULD)** Make the build reproducible for its recipients and separate editable sources from distributed outputs.
*Why:* A factory, a repairer and a kit builder need different instructions for the same revision.
*Verified by:* A clean build with documented tool and library versions, source rights, attribution, fabrication and assembly instructions, test limits and repair information. Check access and redistribution rights before publishing third-party CAD. Keep archives and generated executables out of Git under K22-REPO-05. Apply the [release standard](../releases.md) to distributed artifacts and the [release checklist](../../templates/release-checklist.md) to public releases. Track the physical BOM separately from the software SBOM.

## Review practice

Copy the review and interface records into the product's versioned documentation.
Use a short manifest listing the actual source revisions and file hashes, excluding
review notes to avoid a circular hash. Compare it to the build before reviewing.
Include relevant process, tool, fixture and configuration changes in that comparison.
Keep restricted supplier data and sensitive logs in approved storage and cite their
stable record IDs. Keep credentials and per-device secrets out of the records.

Review changed firmware and software under the [SDLC](../../policies/sdlc.md),
[testing](../testing.md), [dependency](../dependencies.md) and
[CI/CD](../ci-cd.md) standards. Include debug, update, recovery and physical access
in the product threat model. The [repository checker](../../tools/Test-RepoConformance.ps1)
covers repository rules. The [hardware check](../../tools/Test-HardwareReview.ps1)
checks the review index. Human reviewers inspect the underlying evidence.

## Check a record

From a trusted standards checkout, copy the templates once to a new review
directory. Use local regular files. In this example the product repository is
a sibling directory and contains the actual build manifest. Start with a new
review path to preserve prior decisions.

```powershell
$build = '../product/build-manifest.txt'
$review = '../product/review.md'
if(Test-Path -LiteralPath $review) { throw 'Choose a new review file' }
Copy-Item -LiteralPath templates/hardware/review.md -Destination $review
(Get-FileHash -LiteralPath $build -Algorithm SHA256).Hash.ToLowerInvariant()
```

Compare the manifest to the sources, variants and artifacts you will use. Put
that digest in the copied review. Record the evidence and run the checker with
PowerShell 7.4 or later. The starter deliberately holds every stage.

```powershell
pwsh -NoProfile -File tools/Test-HardwareReview.ps1 -ManifestPath $build -ReviewPath $review -Through Prototype
```

Choose `Prototype`, `Power`, `Qualification` or `Production`. Nonzero means hold or
invalid input. The command checks the manifest digest, ordered index, permitted
states, record references and brief reasons. Use a nonempty manifest and keep
the review file within 1 MiB. Keep later work open until due.
Zero means the index is complete through the selected stage. No evidence link
is opened and no measurement, identity or decision is authenticated. Reviewers
check every referenced record, any departures and the actual build. Replacing a
hash alone cannot refresh evidence.

To check the published profiles and run the offline regression cases, use
`pwsh -NoProfile -File tools/Test-HardwareReview.ps1 -SelfTest`.
