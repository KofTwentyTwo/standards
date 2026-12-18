# Threat model: standards distribution

- **Version reviewed:** v1.0.0 standards baseline
- **Last updated:** 2026-12-17
- **Status:** Implementation reviewed; provisioning is verified in the release checklist.

## Product and actors

This public repository distributes engineering guidance, configurations, templates,
and scripts. Consumers download a versioned bundle or call reusable workflows pinned
to a commit. The bundle does not run an application or collect consumer data.
Contributors submit changes; the maintainer reviews and merges PRs, creates protected
version tags, and approves publication. GitHub-hosted Actions runners build artifacts;
GitHub stores releases, environment secrets, and attestations. Upstream Actions are
third-party code trusted only at reviewed, pinned versions.

## Data flow and boundaries

```mermaid
flowchart LR
    contributor[Contributor] --> pr[Pull request]
    pr --> gates[CI and maintainer review]
    gates --> main[Protected main]
    main --> proposal[Version and changelog PR]
    proposal --> gates
    main --> tag[Maintainer-created protected tag]
    tag --> build[Reusable gated build]
    build --> draft[Draft assets and attestations]
    draft --> approval[Release environment approval]
    approval --> release[Immutable GitHub Release]
    release --> consumer[Consumer verifies and extracts]
```

Untrusted PR content cannot access version-bot or publication secrets. The
`release-automation` environment admits only protected `main`; its App key is used
after CI succeeds. The `release` environment admits only protected `v*` tags and
requires maintainer approval. Tokens are scoped per job and revoked on completion.
Publishing checks GitHub's immutability setting before creating the draft.

## External interfaces and assets

| Interface | Data and authentication | Validation |
| --- | --- | --- |
| Git checkout and archive | Public source, tagged commit | Main ancestry, committed version/manifest/changelog |
| GitHub REST API | App installation token or job-scoped `GITHUB_TOKEN` over HTTPS | Release PR, maintainer-approved preflight checklist, immutability setting |
| Actions secrets | App private key in named environments | Deployment policy, reviewed job definitions, no repository secret |
| OIDC attestations | GitHub-signed build provenance | Consumer `gh attestation verify` |
| Local hardware review | Caller-selected manifest and review files, no credentials | Trusted template, fixed row keys, bounded review size and manifest digest |
| Release downloads | Versioned archives, manifest, notes, checksums | HTTPS, checksum and provenance verification |

Assets are the App credential, integrity of standards and executable tooling,
protected source history, release tags, artifact bytes, and distribution availability.

## Threats and controls

| Threat / STRIDE category | Control | Remaining condition |
| --- | --- | --- |
| Forged or malicious contribution / spoofing | Signed commits, DCO, PR gates and maintainer review | Review remains accountable to a human |
| Modified source or artifact / tampering | Commit-based archives, checksums, attestations, immutable publication | Consumer must verify downloads |
| Disputed release origin / repudiation | Protected tagged commit, manifest SHA, release checklist, attestations | Maintainer reviews checklist evidence |
| Credential theft / information disclosure | Environment restrictions, scoped App installation, ephemeral tokens, secret scans | EX-0006 must remain open and unexpired |
| Failed or duplicate publication / denial of service | Timeouts, per-tag concurrency, draft-first upload, no replacement | Failed unpublished drafts need maintainer recovery |
| Workflow privilege escalation | SHA-pinned Actions, no cached release dependencies, no App ruleset bypass | Compromised trusted action remains a supply-chain risk |

## Exceptions and review

[EX-0006](../../exceptions/register.md#ex-0006) covers main-only access to the version
bot's key. Existing single-maintainer review uses
[EX-0001](../../exceptions/register.md#ex-0001). Review this model with the implementation
PR and each MINOR/MAJOR checklist; update it when credentials, channels, or workflow
trust boundaries change.

## Review log

- **2026-12-17, proposed hardware profiles.** The offline checker reads local
  files supplied by the operator. Use a trusted standards checkout and local
  regular files. No evidence reference is executed or fetched. CI exercises
  synthetic records without credentials. A stale or reordered row can hide a
  failed check, so tests mutate each index entry. An editor can still supply
  false evidence or a matching pair of stale files. The reviewer checks the
  manifest against the actual build and inspects records before authorizing work.
  There is no connection to production equipment or release credentials.

- **Prepared AppKit signing extension, 2026-10-10:** Explicit owned-file selection
  excludes third-party binaries from re-signing, retains their hashes and requires
  their presence in final archives. Catalog preparation parses owned/preserved
  `.exe`/`.dll` headers before writes; already corrupt dependencies cannot pass
  solely because hashes are unchanged. Final owned binaries and installers require
  publisher, trust, SHA256 and timestamp checks before upload or publication. The
  SignTool packaging wrapper preserves valid signatures and refuses invalid ones.
  NuGet signs before packing and checks embedded DLL bytes. Existing protected
  release-environment OIDC boundaries remain; real AppKit identity/profile access
  and signatures are still unproved. The helper reference and consumer rollout
  remain pending review/publication; this entry is not deployment evidence.

- **2026-10-10, v1.0.0:** Reviewed changes since v0.1.2: mandatory applicable badge
  participation and parser fuzzing, completed passing self-assessment, professional
  release text, scoped frontend audit exception, and unsigned-file-only Windows
  signing with verification before packing. Distribution credentials, channels,
  environment restrictions and provenance boundaries remain unchanged. Badge
  metadata adds a public provider link; fuzzing executes synthetic local inputs.
  Signing continues to use the Windows consumer's existing Azure OIDC boundary.
  The most likely release interruption remains a failed gate or unpublished draft;
  recovery preserves tags and immutable assets. The highest-impact distribution
  threat remains a compromised credential or pinned Action, constrained by the
  existing scoped tokens, protected environments and required checks. Windows
  publish/resource and launch-smoke limitations remain tracked in
  [issue #22](https://github.com/KofTwentyTwo/standards/issues/22); consumer workarounds
  and rehearsal expectations are recorded in [release guidance](../releases.md#known-limitations).

- **2026-10-10, v0.1.2:** Reviewed the explicit reusable-workflow secret contract
  after the unpublished v0.1.1 publisher failed. Only the named App key is passed;
  its value remains restricted to the reviewer-protected tag environment. Nested
  CI receives no secrets, and permissions, interfaces, and recovery boundaries
  remain unchanged. Failed version tags stay reserved.

- **2026-10-10, v0.1.0:** Reviewed source-only packaging, release-PR validation,
  preflight approval, App token scopes, environment restrictions, provenance, and
  immutable publication. Main and tag protections remain in place. Most likely
  failure is incomplete draft publication; recovery retains the tag and replaces
  no published assets. Highest-impact threat is a compromised credential or upstream
  Action; restricted environments, scoped installation, reviewed SHA pins, and
  required PR gates limit its reach. Provisioning and live checks are recorded in
  the first-release checklist. Existing Scorecard process findings are recorded in
  [their dispositions](scorecard-dispositions.md); EX-0001 retains the accepted
  single-maintainer risk.
