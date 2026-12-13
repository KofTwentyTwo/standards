# CI/CD standard

How KofTwentyTwo pipelines are built and secured. **Gitea Actions on
[git.kof22.com](https://git.kof22.com) is the canonical CI platform**: workflows live in
`.gitea/workflows/` and call the shared reusable workflows in
[`KofTwentyTwo/ci-workflows`](https://git.kof22.com/KofTwentyTwo/ci-workflows).
Repositories still hosted on GitHub run on **GitHub Actions** and call the reusable
workflows in this repository's [`.github/workflows/`](../.github/workflows). CircleCI and
GitHub Actions are being retired for repositories that have moved to Gitea.

Every requirement below applies on both forges. Where the mechanism differs, the
requirement names the Gitea and the GitHub way. Calling the shared workflows is the
expected way to comply on either forge.

## Forges and shared workflows

| | Gitea (canonical) | GitHub (still supported) |
| --- | --- | --- |
| Workflow files | `.gitea/workflows/*.yaml` | `.github/workflows/*.yml` |
| Shared workflows | `KofTwentyTwo/ci-workflows/.gitea/workflows/` | `KofTwentyTwo/standards/.github/workflows/` |
| Call syntax | `uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/<name>.yaml@<ref>` | `uses: KofTwentyTwo/standards/.github/workflows/<name>.yml@<sha>` |
| Runners | Organization-owned self-hosted runners that meet [runner isolation](#self-hosted-runner-isolation) | GitHub-hosted runners only |
| Dependency updates | Renovate ([`K22-DEP-20`](dependencies.md#updating)) | Dependabot (or Renovate) |
| Security results | SARIF and JSON reports kept as workflow artifacts; the job fails on findings | Uploaded to GitHub code scanning; the job fails on findings |

The Gitea `self:` prefix resolves the workflow on git.kof22.com itself, so a call never
reaches outside the forge for first-party code.

### Shared Gitea workflows

`KofTwentyTwo/ci-workflows` is versioned with Semantic Versioning. Every release is a
protected tag `vX.Y.Z`, and a moving major tag (`v1`) points at the latest release of
that major version.

| Workflow | Kind | What it does |
| --- | --- | --- |
| `pr-gates.yaml` | Reusable gate | Conventional Commit title of the change, DCO `Signed-off-by:` on every commit matching its author, and new-dependency review (OSV-Scanner over the lock-file diff, license allowlist) |
| `security.yaml` | Reusable gate | The [portable security gates](#portable-security-gates): gitleaks over full history, Trivy SCA and config scan, OSV-Scanner malicious-package check, zizmor and actionlint on `.gitea/workflows/` and `.github/workflows/`, and a CycloneDX 1.6 SBOM of the resolved dependency graph |
| `maven.yaml`, `gradle.yaml`, `node.yaml`, `go.yaml`, `windows.yaml`, `macos.yaml`, `android.yaml`, `container.yaml`, `lint.yaml` | Build | The language or platform build, tests, coverage and format gates |
| `release-maven.yaml` | Release | Maven artifacts (single module or reactor) |
| `release-qqq-all.yaml` | Release | The QQQ family: every QRun-IO QQQ module released together at one version, in dependency order |
| `release-node.yaml` | Release | npm packages and Node applications |
| `release-dotnet.yaml` | Release | NuGet packages and .NET applications |
| `release-mobile.yaml` | Release | Android (AAB/APK) and iOS (IPA) builds for store distribution |

The release workflows share one contract ([releases](releases.md#gitea-releases)): a
protected `vX.Y.Z` tag, every main gate re-run, a draft release first, a CycloneDX 1.6
SBOM per shipped artifact, `SHA256SUMS`, signed provenance, then publication. A
repository adopts each release workflow as it ships in a `ci-workflows` release; until
the one it needs is available, it uses the build workflow's own release mode (for
example `maven.yaml` on a `vX.Y.Z` tag, or `node.yaml` with `publish: true`) and records
that in the release checklist ([`K22-REL-12`](releases.md#release-process)).

A Gitea caller looks like this:

```yaml
name: build
on:
  push:
permissions:
  contents: read
jobs:
  gates:
    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/pr-gates.yaml@v1
  security:
    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/security.yaml@v1
  build:
    uses: self:KofTwentyTwo/ci-workflows/.gitea/workflows/gradle.yaml@v1
    with:
      commands: |
        ./gradlew --no-daemon check
```

## Required checks

**K22-CI-01 (MUST)** Every change to `main` runs these checks, and the branch protection
([`K22-REPO-20`](repository.md#branch-and-tag-protection)) requires all of them:

| Check (status context) | What it gates | Provided by (Gitea / GitHub) |
| --- | --- | --- |
| `pr / title` | PR title is a valid [Conventional Commit](https://www.conventionalcommits.org/en/v1.0.0/) header | `pr-gates.yaml` / `pr.yml` |
| `pr / dco` | Every commit carries a `Signed-off-by` matching its author | `pr-gates.yaml` / `pr.yml` |
| `pr / dependency-review` | No added dependency with a known vulnerability or a license outside the allowlist | `pr-gates.yaml` / `pr.yml` |
| `security / secrets` | No secret anywhere in the change or in history | `security.yaml` / `security.yml` |
| `security / sca` | No HIGH or CRITICAL vulnerability, and no package flagged as malicious (OSV `MAL-` advisories), in the resolved dependency graph | `security.yaml` / `security.yml` |
| `security / workflows` | Workflow files pass zizmor and actionlint | `security.yaml` / `security.yml` |
| `codeql / analyze (<language>)` | No CodeQL alert at *high* severity or above | CodeQL CLI in the build / `codeql.yml` |
| `ci / build-test` (.NET) | Locked restore, zero-warning build, tests, coverage gate | `windows.yaml` / `dotnet.yml` |
| `ci / format` (.NET) | `dotnet format --verify-no-changes --severity warn`: Kingsrook layout, style, analyzers | `windows.yaml` / `dotnet.yml` |
| `ci / ui-tests` (.NET apps with UI tests) | FlaUI end-to-end tests against the built app | `windows.yaml` / `dotnet.yml` |
| Other languages | The language profile's build, test, coverage, and format commands | language workflow |

On Gitea a status context is named `<caller workflow> / <job> (<event>)`, for example
`build / security (push)`, and the branch protection lists them as glob patterns
(`build / security*`). Gitea CI runs on `push` ([`K22-CI-13`](#workflow-security)); a pull
request shows the status of the push run on its head commit.
*Why:* the merge gate is the same in every repository and cannot be skipped.
*Verified by:* conformance checker (required contexts in the GitHub ruleset; required
status-check patterns in the Gitea branch protection, confirmed by review). *Maps to:*
OSPS-QA-03.01, OSPS-QA-06.01, OSPS-VM-05.03, OSPS-VM-06.02.

**K22-CI-02 (MUST)** CI runs the automated test suite on every pull request and every
push to `main`; a change that removes or skips tests needs a stated reason in the PR.
*Why:* nothing reaches `main` untested. *Verified by:* the language workflow; review.
*Maps to:* OSPS-QA-06.01.

**K22-CI-03 (MUST)** Every check runs the same commands a developer runs locally
(build, test, format, lint), documented in `CONTRIBUTING.md`. CI adds gates; it never
uses different settings that would make a local pass meaningless.
*Why:* fast feedback at the desk, no surprises in CI. *Verified by:* review.
*Maps to:* OSPS-QA-06.02.

## Workflow security

These rules apply to `.gitea/workflows/` and `.github/workflows/` alike.

**K22-CI-10 (MUST)** Every workflow sets `permissions: {}` (or `contents: read`) at the
top level and grants each job only the scopes it uses.
*Why:* a compromised step can only do what its job was allowed to do. *Verified by:*
zizmor (`excessive-permissions`), conformance checker. *Maps to:* OSPS-AC-04.01,
OSPS-AC-04.02.

**K22-CI-11 (MUST)** Every third-party action and reusable workflow is referenced by a
full 40-character commit SHA with the version in a trailing comment, for example
`uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1`. Every
container image is referenced by digest. The one exception is the first-party
`KofTwentyTwo/ci-workflows` repository on git.kof22.com: its build and gate workflows may
be referenced by a protected release tag (`@v1`, `@v1.4.2`), because those tags are
protected ([`K22-REPO-21`](repository.md#branch-and-tag-protection)) and created only by
the maintainer; release workflows need a full SHA or an exact `vX.Y.Z`
([`K22-CI-30`](#release-pipelines)). Renovate (Gitea) or Dependabot (GitHub) keeps the
SHAs current; container digests used inside workflows are updated with each release of
the shared workflows, and callers pick them up by updating their pin.
*Why:* tags are mutable; a hijacked tag is the most common Actions supply-chain attack.
*Verified by:* zizmor (`unpinned-uses`, `unpinned-images`), conformance checker.

**K22-CI-12 (MUST)** Untrusted input (pull request titles, bodies, branch names, commit
messages, issue text, artifact contents) is never interpolated into a `run:` script, or
into a `commands:` input that a shared Gitea workflow runs as a script. It is passed
through an environment variable and treated as data.
*Why:* `${{ github.event.pull_request.title }}` inside `run:` is a shell injection.
*Verified by:* zizmor (`template-injection`), conformance checker (`run:` and
`commands:`). *Maps to:* OSPS-BR-01.01, OSPS-BR-01.04.

**K22-CI-13 (MUST)** Code from a pull request never runs with access to secrets or a
write token: `pull_request_target` and `workflow_run` are not used to check out or
execute pull request code, and workflows that handle untrusted code have no secrets. On
Gitea, workflows trigger on `push`, `schedule`, or `workflow_dispatch`; fork pull
requests are reviewed before their branch is pushed to the repository.
*Why:* this is how fork pull requests steal credentials. *Verified by:* zizmor
(`dangerous-triggers`); conformance checker (Gitea triggers). *Maps to:* OSPS-BR-01.03.

**K22-CI-14 (MUST)** `actions/checkout` sets `persist-credentials: false` unless a later
step must push, and that job is documented.
*Why:* a token left in `.git/config` is readable by every later step. *Verified by:*
zizmor (`artipacked`).

**K22-CI-15 (MUST)** Release and publishing jobs do not restore caches.
*Why:* a poisoned cache written by a pull request run must never reach a release.
*Verified by:* zizmor (`cache-poisoning`).

**K22-CI-16 (MUST)** Long-lived secrets are avoided. Signing, package publishing, and
cloud access use OIDC federation where the service supports it (Azure Trusted Signing,
nuget.org trusted publishing, PyPI and npm trusted publishing). Any remaining secret:

- on GitHub, lives in a GitHub **environment** whose deployment rules allow only
  protected `v*` tags;
- on Gitea, which has no deployment environments, lives at the **organization** level
  and is consumed only by the shared release jobs in `KofTwentyTwo/ci-workflows`, which
  run only on protected `v*` tags; repositories hold no repository-level secrets.

*Why:* nothing to leak, nothing to rotate, and secrets reachable only from a release.
*Verified by:* conformance checker (GitHub environments and secrets inventory; Gitea
repository secrets listed for review); review. *Maps to:* OSPS-BR-07.02.

**K22-CI-17 (MUST)** Product repositories on GitHub run only on GitHub-hosted runners;
self-hosted runners are never attached to a public GitHub repository. Gitea
repositories run only on the organization's runners, and those runners meet the
[runner isolation](#self-hosted-runner-isolation) rules.
*Why:* untrusted code on a persistent host can steal secrets and poison later builds.
*Verified by:* conformance checker (GitHub runners API and `runs-on` labels; Gitea
workflow triggers); review of runner configuration.

**K22-CI-18 (SHOULD)** Every job sets `timeout-minutes`, and workflows set
`concurrency` so superseded runs are cancelled.
*Why:* hung jobs waste minutes and delay feedback. *Verified by:* actionlint (where
supported); review.

### Self-hosted runner isolation

Gitea runners are self-hosted by design. A runner that executes Product CI:

1. is registered to the organization (`KofTwentyTwo`, `QRun-IO`), never globally, and
   runs no other workload;
2. runs every job in a fresh container (or a fresh VM for macOS and Windows) that is
   destroyed when the job ends; nothing from one job survives into the next, apart from
   dependency caches that release jobs never restore ([`K22-CI-15`](#workflow-security));
3. never mounts the host Docker socket or host paths into a job; Testcontainers and
   image builds use a per-job rootless or sidecar Docker daemon;
4. runs only workflows triggered by trusted events ([`K22-CI-13`](#workflow-security)), so
   fork code never reaches it before review;
5. holds no credentials on the host; job secrets come from the forge for that job only;
6. reaches only the network it needs (forge, package registries, the services under
   test), and its host is patched on the same schedule as other servers;
7. that keeps state between jobs (Apple Silicon macOS hosts for Xcode and Simulator
   work) runs only the repositories it is labelled for, cleans simulator and keychain
   state after every job, and is recorded in an exception until it meets rule 2.

## Security scanning

**K22-CI-20 (MUST)** Secrets are scanned on every push and pull request with gitleaks
over the full history (fetch depth 0), in addition to GitHub push protection where
the repository is on GitHub, and locally in pre-commit.
*Why:* defense in depth; push protection does not cover every token format, and Gitea
has none. *Verified by:* `security / secrets`. *Maps to:* OSPS-BR-07.01.

**K22-CI-21 (MUST)** Software composition analysis (Trivy, filesystem mode, reading
the lock files) blocks HIGH and CRITICAL vulnerabilities, OSV-Scanner blocks packages
with OSV `MAL-` (malicious package) advisories, and both run on every pull request, every
push to `main`, and weekly so new advisories are caught between changes. Results are
uploaded to GitHub code scanning on GitHub and kept as SARIF workflow artifacts on Gitea.
*Why:* vulnerabilities are published against code that has not changed.
*Verified by:* `security / sca`. *Maps to:* OSPS-VM-05.03.

**K22-CI-22 (MUST)** Static analysis (CodeQL with the `security-extended` query suite)
runs on every pull request and weekly for each supported language, and blocks alerts of
*high* severity or above. On GitHub this is `codeql.yml`; on Gitea the build runs the
CodeQL CLI (`codeql database analyze ... codeql/<language>-queries:codeql-suites/<language>-security-extended.qls`)
and fails on high-severity results.
*Why:* finds injection, path traversal, and unsafe deserialization before review does.
*Verified by:* `codeql / analyze`. *Maps to:* OSPS-VM-06.02.

**K22-CI-23 (MUST)** Workflow files in `.gitea/workflows/` and `.github/workflows/` are
linted by zizmor (all audits, failing on *medium* severity or above) and actionlint on
every change.
*Why:* the pipeline is code with the most privilege in the repository.
*Verified by:* `security / workflows`.

**K22-CI-24 (SHOULD)** The OpenSSF Scorecard workflow runs weekly and on pushes to
`main`, publishing results. Scorecard supports GitHub (and GitLab) only, so this applies
to repositories hosted or mirrored on GitHub.
*Why:* an independent, public measure of these practices. *Verified by:* Scorecard
badge.

### Portable security gates

The gates that run the same way on any forge, first proven in
[`EX-0016`](../exceptions/register.md#ex-0016) and now implemented by `security.yaml`
and `pr-gates.yaml`. Each one fails the job on findings at or above its threshold.

| Gate | Tool | What it checks | Fails on |
| --- | --- | --- | --- |
| Secrets | gitleaks (`gitleaks git --redact`, fetch depth 0) | The full history and the change | Any finding not in a reviewed allowlist |
| SCA | Trivy (`trivy fs --scanners vuln`) | Lock files and the resolved dependency graph | HIGH or CRITICAL with a fix available, or any CRITICAL |
| Misconfiguration | Trivy (`trivy config`) | Dockerfiles, Kubernetes manifests, IaC | HIGH or CRITICAL |
| Malicious packages | OSV-Scanner (`osv-scanner scan source -r`) | Every lock file against OSV, including `MAL-` advisories | Any `MAL-` advisory |
| Workflow security | zizmor (`--min-severity medium`) | `.gitea/workflows/`, `.github/workflows/` | Medium or above |
| Workflow syntax | actionlint | `.gitea/workflows/`, `.github/workflows/` | Any error |
| SBOM | CycloneDX 1.6 JSON (ecosystem generator) | The resolved graph of what ships | Generation failure; attached to every release ([`K22-REL-06`](releases.md#integrity-and-provenance)) |
| Dependency updates | Renovate (Gitea), Dependabot (GitHub) | Every ecosystem, including workflow references | Not a gate: weekly PRs with a cooldown ([`K22-DEP-20`](dependencies.md#updating)) |

Tool versions are pinned and their downloads verified by SHA-256 inside the shared
workflows; configuration lives in [`configs/security/`](../configs/security).

## Release pipelines

**K22-CI-30 (MUST)** Releases are built only by a workflow triggered by a protected
`v*` tag, through a **shared release workflow**, so the build platform and its
definition are isolated from the calling repository:

- on Gitea, a `release-*.yaml` workflow from `KofTwentyTwo/ci-workflows`
  (`release-maven.yaml`, `release-qqq-all.yaml`, `release-node.yaml`,
  `release-dotnet.yaml`, `release-mobile.yaml`), pinned by full commit SHA or an exact
  release tag `vX.Y.Z` (never a moving major tag), running on organization runners
  that meet [runner isolation](#self-hosted-runner-isolation);
- on GitHub, a reusable workflow from `KofTwentyTwo/standards` (`release-nuget.yml` for
  NuGet packages, `release-velopack.yml` for Windows desktop applications), pinned by
  full SHA, running on a GitHub-hosted runner. Publishing to a registry whose trusted
  publishing binds the token to the calling repository's own workflow file (nuget.org
  does) runs in a job of the caller's tag workflow, after it has verified the
  artifacts' attestations were signed by the reusable workflow.

*Why:* this is what makes provenance trustworthy (SLSA Build L3 on GitHub; see
[releases](releases.md#gitea-releases) for the level claimed on Gitea). *Verified by:*
provenance `builder.id` names the shared workflow; conformance checker (the tag workflow
calls a pinned `KofTwentyTwo/ci-workflows/.gitea/workflows/release-*.yaml` or
`KofTwentyTwo/standards/.github/workflows/release-*.yml`). See [releases](releases.md).

**K22-CI-31 (MUST)** A release re-runs every gate that guards `main` (build, tests,
coverage, security scans) before publishing anything.
*Why:* a tag can only ship what CI would accept. *Verified by:* the release workflow.
