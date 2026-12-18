# ADR-0002: Keep hardware decisions with the build

- **Status:** Proposed
- **Date:** 2026-12-17
- **Proposal:** [Issue 67](https://git.kof22.com/KofTwentyTwo/standards/issues/67)

## Context

A repository can pass every software check before anyone has populated a board.
A single product can have several assembly options and suppliers. A prototype
order, first power and production face different risks. A reviewer needs to
know exactly which combination an observation covers.

## Options considered

Adding hardware results to the repository conformance score would make them
easy to find. The checker has no access to physical samples and cannot select
a valid build or authorize a test. A free-form review is easy to start, but a
copied checklist can silently lose rows or preserve obsolete results.

## Decision

Publish recommended hardware profiles and a versioned Markdown index. Keep
the product manifest, technical limits, evidence and human decisions in the
product's review records. Compare the supplied manifest digest and fixed
template rows offline at each requested stage.

## Consequences

The same process works without a particular CAD vendor or online service.
Changes to the template require consumers to reconcile their index when
upgrading the pinned standards. A matching digest identifies bytes, without
authenticating their source. Reviewers still check signed source history, the
actual build, the evidence and regulatory scope. The checker ignores evidence
destinations and has no authority to energize equipment or publish files.
See the [threat model](../security/threat-model.md).
