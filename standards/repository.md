# Repository standard

What every KofTwentyTwo repository contains and how it is configured on its forge.
**Gitea on [git.kof22.com](https://git.kof22.com) is the canonical forge**; repositories
still hosted on GitHub keep the GitHub configuration described alongside. The settings
half of this standard is checked automatically by
[`tools/Test-RepoConformance.ps1`](../tools/Test-RepoConformance.ps1), which reads the
forge from the clone's `origin` remote; the [`templates/repo/`](../templates/repo)
folder holds starting copies of every required file.

Requirements `K22-REPO-01` to `05` apply to all tiers; the rest apply to Product
repositories and are **SHOULD** for Internal ones (see [scope](../policies/README.md#scope)).

## Required files

**K22-REPO-01 (MUST)** The repository has a `LICENSE` file at its root containing an
OSI-approved license. Code defaults to MIT; documentation-only repositories may use
CC BY 4.0. Released artifacts carry the same license file.
*Why:* nobody can legally use, fork, or contribute without it. *Verified by:*
conformance checker (file present, GitHub license detection). *Maps to:* OSPS-LE-02.01,
OSPS-LE-02.02, OSPS-LE-03.01, OSPS-LE-03.02.

**K22-REPO-02 (MUST)** `README.md` states what the project is, its tier, the standards
version it conforms to, how to install and use it, how to build it from source
(toolchain and dependencies included), and links to `SECURITY.md` and `CONTRIBUTING.md`.
A documentation-only repository (no buildable software, like this one) replaces the
install, usage, and build sections with a *How to use* section.
*Why:* the README is the user guide and the build guide. *Verified by:* conformance
checker (file and required headings); review. *Maps to:* OSPS-DO-01.01, OSPS-DO-07.01.

**K22-REPO-03 (MUST)** `.gitignore`, `.gitattributes`, and `.editorconfig` are present.
`.gitattributes` normalizes text to LF (`* text=auto eol=lf`) unless the language
profile says otherwise; `.editorconfig` comes from the language profile in
[`configs/`](../configs).
*Why:* consistent bytes on every OS keep diffs and format gates honest. *Verified by:*
conformance checker.

**K22-REPO-04 (MUST)** No secrets, credentials, private keys, or personal data are ever
committed, and none exist in history. A secret that reaches a commit is treated as
compromised and rotated, even if the commit is rewritten.
*Why:* git history is permanent and public repositories are scraped within minutes.
*Verified by:* gitleaks in pre-commit and CI over the full history
([`K22-CI-20`](ci-cd.md#security-scanning)); GitHub secret scanning with push protection
where the repository is on GitHub. *Maps to:* OSPS-BR-07.01.

**K22-REPO-05 (MUST)** The repository contains no generated executables and no
unreviewable binaries: no compiled output, no packaged dependencies, no archives.
Binary *assets* that are part of the product (icons, images, fonts) are allowed when
their source or generator is in the repository or documented. Build-tool wrapper JARs
(`gradle/wrapper/gradle-wrapper.jar`, `.mvn/wrapper/maven-wrapper.jar`) are allowed
because CI validates their checksums before running them
([`K22-CODE-KT-07`](coding/kotlin.md#requirements)).
*Why:* a binary in source control cannot be reviewed and is a classic place to hide
malicious code. *Verified by:* conformance checker (extension and size scan); review.
*Maps to:* OSPS-QA-05.01, OSPS-QA-05.02.

**K22-REPO-06 (MUST)** `SECURITY.md` names the security contact, says how to report a
vulnerability privately (GitHub private vulnerability reporting where the repository is
on GitHub or has a GitHub mirror; otherwise a private e-mail to the named security
contact, because Gitea has no private advisory channel, and never a Gitea issue),
states the response timeframes from the [security program](../policies/security-program.md#vulnerability-management),
and lists which versions receive security fixes and for how long.
*Why:* a reporter must know where to go and what to expect; a user must know whether
their version is still safe. *Verified by:* conformance checker (file and sections).
*Maps to:* OSPS-VM-01.01, OSPS-VM-02.01, OSPS-VM-03.01, OSPS-DO-04.01, OSPS-DO-05.01.

**K22-REPO-07 (MUST)** `CONTRIBUTING.md` explains how to propose a change, the branch
and commit conventions, the DCO sign-off, how to build and run the tests locally, which
CI checks gate a merge, and what makes a contribution acceptable (tests, docs, no new
warnings). A repository that does not accept contributions says so instead.
*Why:* contributors meet the bar on the first try instead of in review. *Verified by:*
conformance checker (file present). *Maps to:* OSPS-GV-03.01, OSPS-GV-03.02,
OSPS-QA-06.02.

**K22-REPO-08 (MUST)** `CODEOWNERS` (at the root, in `docs/`, `.gitea/`, or `.github/`)
assigns an owner to every path (`* @KofTwentyTwo` at minimum). Gitea reads the same
file and requests review from the owners.
*Why:* review routing and an explicit statement of accountability. *Verified by:*
conformance checker.

**K22-REPO-09 (MUST)** The direct dependencies are declared in the ecosystem's standard
manifest, and a lock file pins the full resolved graph (for example
`packages.lock.json`, `package-lock.json`, `uv.lock`, `Cargo.lock`, `go.sum`,
`Package.resolved`, Gradle `gradle.lockfile`). See [dependencies](dependencies.md).
*Why:* reproducible builds and complete vulnerability scanning both need the resolved
graph. *Verified by:* conformance checker; the SCA scan reads the lock file. *Maps to:*
OSPS-QA-02.01.

**K22-REPO-10 (SHOULD)** Community files that are the same everywhere (code of conduct,
issue and PR templates, funding, support) are inherited from the account-wide
repository rather than copied, unless the repository needs its own: the organization's
`.profile` repository on Gitea, or
[`KofTwentyTwo/.github`](https://github.com/KofTwentyTwo/.github) on GitHub.
*Why:* one place to update. *Verified by:* conformance checker (account repository
exists); GitHub community profile.

**K22-REPO-11 (SHOULD)** The README carries the OpenSSF Scorecard badge (repositories
hosted or mirrored on GitHub; Scorecard does not support Gitea) and, for released
software, links to the latest release and the verification instructions in
[releases](releases.md#verifying-a-release).
*Why:* users can see the security posture before they install. *Verified by:* review.

**K22-REPO-12 (MUST)** Public, open-source Product repositories enroll in the
[OpenSSF Best Practices program](https://www.bestpractices.dev/en), link their actual
project badge from the README, and maintain an evidence-backed assessment in
`docs/security/best-practices.md`. Reassess at least every 90 days and before each
MINOR or MAJOR release. Record applicability, evidence path, and the actual project
URL in `docs/security/assurance.json` using the [starter record](../templates/repo/docs/security/assurance.json);
its `fuzzing.workflow` names the CI workflow that runs the fuzz command, in
`.gitea/workflows/` (canonical) or `.github/workflows/`.
Private repositories record their scope and reason instead; Internal repositories
follow the tier rules above. Registration obstacles require a dated exception, not
a placeholder badge or a claim of passing. A passing badge is the adoption target;
enrollment alone does not demonstrate that every criterion is met.
*Why:* a public assessment makes security practice gaps visible and accountable.
*Verified by:* conformance checker (record, evidence and badge link); maintainer
review of the provider's project page, repository identity, and criterion answers.

## Forge and remotes

**K22-REPO-13 (SHOULD)** A repository's `origin` remote is its canonical forge:
`ssh://git@git.kof22.com:22/<owner>/<repo>.git` (or the HTTPS URL) for Gitea-hosted
repositories, `github.com` only while a repository is still hosted on GitHub. A
read-only mirror is a second remote named after its host (`github`), kept current by a
Gitea push mirror, and never pushed to by hand. New repositories are created on Gitea.
*Why:* one source of truth for history, protection, CI, and releases; a mirror that
can be pushed to directly bypasses every gate. *Verified by:* conformance checker
(`origin` host).

## Existing QRun Maven repositories on develop

On git.kof22.com only, the following alternative applies while the default branch
is `develop` in `QRun-IO/qqq`, `QRun-IO/qbit-assistant`, `QRun-IO/qbit-quick-search`
and `QRun-IO/qbit-scripting`. It ends for each repository when it adopts `main`.
Studio and new projects use the ordinary rules below.

For these four repositories, assess the following evidence in the release checklist.
The checker reports the listed settings for **REVIEW**. A review result does not
certify release readiness. Preserve existing protections.

- **K22-REPO-20 and K22-CI-01.** Where there are no branch rules, use the reviewed
  `develop` pull request, its signed commit and the passing checks for the exact
  source as evidence. Verify DCO, resolution of review findings, an up-to-date
  base and the signed merge result. Recheck the merged tree before tagging.
- **K22-REPO-21.** Individual version protections can replace a wildcard. Confirm
  that the exact version being released has a rule for the maintainer alone before
  creating the tag. Record approval, verify the annotated tag signature and its
  target, then compare the remote tag and provenance to that commit. Never move
  or reuse a version. Keep publishing credentials on trusted release runners.
- **K22-REPO-22.** Squash the reviewed change. The forge can offer additional
  merge methods, and topic branch cleanup can be manual. Squash must be available.
- **K22-REPO-40.** The wiki can stay enabled. Keep issues available and maintain
  authoritative product documentation in version control.

*Why:* source and release checks can be verified without moving active work to a
different branch or changing repository defaults. *Verified by:* Gitea settings,
PR and run links, release checklist, signature and artifact verification. Missing
evidence blocks release. No exception to signing, required tests or scans is implied.
See [the decision record](https://git.kof22.com/KofTwentyTwo/standards/issues/75).

## Branch and tag protection

On GitHub, protection is configured with **repository rulesets**, never with legacy
branch protection, so it is inspectable through the API and exportable. On Gitea it is
configured with a **branch protection rule** for `main` and a **tag protection** rule
for `v*`, both readable through the Gitea API.

**K22-REPO-20 (MUST)** The default branch is named `main` and protected (a GitHub ruleset
named `protect-main`, or a Gitea branch protection rule named `main`) so that it:

- blocks deletion and force pushes;
- requires a pull request for every change (no direct pushes), with all review threads
  resolved before merging;
- requires the status checks listed in [CI/CD](ci-cd.md#required-checks) to pass, with
  the branch up to date with `main` before merging;
- requires linear history;
- requires signed commits (on Gitea, each contributor's SSH or GPG signing key is
  added to their Gitea account so the forge can verify it), and every commit carries a
  DCO `Signed-off-by:` trailer checked by `pr / dco`.

With one maintainer, the required approval count is `0` and the automated review gate
of [`K22-SDLC-12`](../policies/sdlc.md#build) applies. With two or more maintainers it
is `1`, stale approvals are dismissed on push, and the last pusher cannot approve.
The ruleset has **no bypass actors** (on Gitea, no push allow-list and no admin
override).

On Gitea the rule sets: *Disable push* (no direct pushes; merges only through pull
requests), force push disabled, *Require signed commits*, *Enable status check* with the
[required check](ci-cd.md#required-checks) patterns, *Block merge if pull request is
outdated*, *Block merge on rejected reviews*, the required approvals above with
*Dismiss stale approvals*, and, where the server offers it, *Block admin merge
override*. Linear history comes from squash-only merging (`K22-REPO-22`). Gitea has no
review-thread resolution gate; reviewers resolve or answer every comment before
approving.
*Why:* every change to `main` is reviewed, tested, attributable, and reversible.
*Verified by:* conformance checker (GitHub ruleset API; Gitea branch protection API). *Maps to:* OSPS-AC-03.01,
OSPS-AC-03.02, OSPS-QA-03.01, OSPS-QA-07.01 (see exception EX-0001).

**K22-REPO-21 (MUST)** Release tags are protected by a ruleset named
`protect-release-tags` targeting `refs/tags/v*` that blocks creation, deletion, update,
and force push, with the **repository admin role as its only bypass actor** so that
only the maintainer can create a release tag. This is the one place a bypass actor is
allowed: it lets the maintainer *create* tags, and no rule exists that would let anyone
move or delete one.
On Gitea, a tag protection rule for `v*` allows only the maintainer (a named user or
the maintainers team) to create release tags; nobody else can create, move, or delete
them. Gitea cannot separate creating a tag from deleting it, so the maintainer never
moves or deletes a published tag, and the release's `SHA256SUMS` and signed provenance
record the commit each tag must point at
([`K22-REL-07`](releases.md#integrity-and-provenance)).
*Why:* a published version must always point at the same commit. *Verified by:*
conformance checker (GitHub ruleset API; Gitea tag protection API). *Maps to:*
OSPS-BR-02.01.

**K22-REPO-22 (MUST)** Pull requests merge by **squash only**; the squash commit title
is the pull request title and its body the pull request body. Merged head branches are
deleted automatically.
On Gitea, *Squash* is the only merge style allowed and the default, and *Delete pull
request branch after merge by default* is on; the squash message keeps the pull request
title as its first line.
*Why:* one reviewed change per commit on `main`, with a Conventional Commit title the
changelog can trust. *Verified by:* conformance checker (repository merge settings).

## Security settings

**K22-REPO-30 (MUST)** The forge's security features, or their equivalents, are enabled:

| Control | GitHub | Gitea |
| --- | --- | --- |
| Private vulnerability reports | Private vulnerability reporting | Private e-mail to the security contact in `SECURITY.md` (Gitea has no private advisories) |
| Secret detection | Secret scanning with push protection | gitleaks in pre-commit and the required `security / secrets` gate |
| Vulnerable dependencies | Dependabot alerts and security updates | Renovate with vulnerability alerts, plus the required `security / sca` gate |
| Code scanning | CodeQL | CodeQL CLI in the build ([`K22-CI-22`](ci-cd.md#security-scanning)) |
| Immutable releases | Immutable releases setting | Draft-first releases whose assets are never replaced ([`K22-REL-07`](releases.md#integrity-and-provenance)) |

Gitea repositories commit a Renovate configuration (`renovate.json` or
`.gitea/renovate.json`, from the [template](../templates/repo/renovate.json)), the Gitea
equivalent of Dependabot; GitHub repositories commit `.github/dependabot.yml` or a
Renovate configuration.
*Why:* each closes a whole class of risk. *Verified by:* conformance checker (GitHub
settings API; Renovate configuration on Gitea, with the rest confirmed by review).
*Maps to:* OSPS-VM-03.01, OSPS-BR-07.01.

**K22-REPO-31 (MUST)** Actions is configured so that the default job token is
**read-only**, workflows cannot create or approve pull requests, and workflow runs from
first-time and outside contributors require approval. On Gitea, where the job token's
scope and fork approval are set by the server and the repository's Actions settings,
workflows also declare `permissions:` ([`K22-CI-10`](ci-cd.md#workflow-security)) and
run only on trusted events ([`K22-CI-13`](ci-cd.md#workflow-security)).
*Why:* a compromised or malicious workflow starts with the least power possible.
*Verified by:* conformance checker (GitHub Actions permissions API); review of the Gitea
Actions settings. *Maps to:* OSPS-AC-04.01.

**K22-REPO-32 (SHOULD)** Allowed actions are restricted to GitHub-authored actions,
verified creators, and actions explicitly listed by the maintainer. Gitea has no such
setting; SHA pinning ([`K22-CI-11`](ci-cd.md#workflow-security)) and the first-party
`KofTwentyTwo/ci-workflows` are the control there.
*Why:* limits the third-party code that can run with repository credentials.
*Verified by:* conformance checker (warning only).

## Repository hygiene

**K22-REPO-40 (MUST)** Issues are enabled on Product repositories as the public channel
for bugs, questions, and proposals; the wiki is disabled so documentation lives in
version control.
*Why:* public discussion of changes, and reviewed docs. *Verified by:* conformance
checker. *Maps to:* OSPS-GV-02.01, OSPS-DO-02.01.

**K22-REPO-41 (SHOULD)** The repository has a description and topics, and the
homepage (Gitea: *Website*) points to documentation or the latest release.
*Why:* findability. *Verified by:* conformance checker (warning only).

**K22-REPO-42 (MUST)** The account-wide project inventory in
[`MAINTAINERS.md`](../MAINTAINERS.md#repositories) lists every Product repository.
*Why:* consumers can see every codebase that makes up KofTwentyTwo software and who has
access to it. *Verified by:* conformance checker (cross-check). *Maps to:*
OSPS-QA-04.01, OSPS-GV-01.01.
