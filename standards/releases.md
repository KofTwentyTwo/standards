# Release standard

How KofTwentyTwo versions, builds, signs, attests, publishes, supports, and documents
releases. Releases are built only by shared release workflows
([`K22-CI-30`](ci-cd.md#release-pipelines)): on Gitea (git.kof22.com, the canonical
forge) the `release-*.yaml` workflows in `KofTwentyTwo/ci-workflows`; on GitHub the
`release-*.yml` workflows in this repository.

## Versioning

**K22-REL-01 (MUST)** Releases use [Semantic Versioning 2.0](https://semver.org) and
are tagged `vMAJOR.MINOR.PATCH` on a commit of `main` (or of a supported
`release/<major>.<minor>` branch). A version with a prerelease suffix
(`v1.4.0-beta.2`) is a prerelease and is published on the prerelease channel. The tag
is the single source of the version; build files hold only the next expected version
for local builds. A version number is never reused, even after a release is withdrawn.
*Why:* a version identifies exactly one build, forever. *Verified by:* release workflow
tag validation; `protect-release-tags` ruleset. *Maps to:* OSPS-BR-02.01.

**K22-REL-02 (MUST)** Every release is a forge release (a Gitea release, or a GitHub
Release for repositories on GitHub) with notes generated from the Conventional Commit
titles merged since the previous release, grouped by type, with breaking changes and
security fixes (with advisory links) listed first.
*Why:* users can see what changed and whether they need to act. *Verified by:* the
release workflow. *Maps to:* OSPS-BR-04.01.

**K22-REL-03 (MUST)** Every release asset's file name contains the version (or the asset
is a fixed-name channel file listed with its hash in the release's `SHA256SUMS`).
*Why:* an asset found in the wild can be traced to its release. *Verified by:* release
workflow. *Maps to:* OSPS-BR-02.02.

## Integrity and provenance

**K22-REL-04 (MUST)** Every release asset is listed in a `SHA256SUMS` file published
with the release, and has signed SLSA build provenance created by the shared release
workflow: a GitHub artifact attestation (Sigstore) on GitHub, or an in-toto SLSA
provenance statement signed with cosign and attached to the release on Gitea
([Gitea releases](#gitea-releases)).
*Why:* anyone can verify that an asset is unmodified and was built by the KofTwentyTwo
pipeline from a specific commit. *Verified by:* `gh attestation verify` (GitHub);
`cosign verify-blob-attestation` (Gitea). *Maps to:* OSPS-BR-06.01, SLSA Build L3
(GitHub), SLSA Build L2 (Gitea).

**K22-REL-05 (MUST)** Platform code signing is applied where the platform expects it:

| Artifact | Signing |
| --- | --- |
| Windows executables, DLLs, installers, MSIX | Authenticode, through Azure Trusted Signing with a timestamp |
| macOS applications and installers | Developer ID signature, notarized and stapled |
| NuGet packages | Published through nuget.org trusted publishing (repository-signed by nuget.org) |
| Container images | Keyless Sigstore signature plus attestation |

*Why:* the operating system and package manager can verify the publisher before
anything runs. *Verified by:* release workflow; `Get-AuthenticodeSignature`,
`codesign --verify`, `spctl`. See exception [EX-0002](../exceptions/register.md#ex-0002)
for Windows signing during identity validation.

**K22-REL-06 (MUST)** Every release that ships compiled software includes a
[CycloneDX](https://cyclonedx.org/) 1.6 SBOM (JSON) for each shipped artifact, generated
in the release workflow from the resolved dependency graph, attached to the release and
attested (GitHub attestation, or a cosign-signed attestation with predicate type
`https://cyclonedx.org/bom` on Gitea).
*Why:* consumers can check what they are running against new advisories.
*Verified by:* release assets; `gh attestation verify --predicate-type
https://cyclonedx.org/bom` or `cosign verify-blob-attestation --type cyclonedx`.
*Maps to:* OSPS-QA-02.02.

**K22-REL-07 (MUST)** Releases are immutable. The workflow creates a draft, uploads every
asset and the notes, then publishes; published assets are never replaced. A broken
release is fixed by a new version, and the broken release's notes say so.
On Gitea, which has no immutable-release setting, the shared release workflow refuses
to run when a release for the tag already exists, never deletes or replaces an asset,
and creates the release as a draft that is published only after every asset, the
`SHA256SUMS`, the SBOMs and the signed provenance are attached.
*Why:* a published release must mean the same bytes for everyone, forever.
*Verified by:* repository immutable-releases setting on GitHub
([`K22-REPO-30`](repository.md#security-settings)); the shared release workflow and the
protected `v*` tags on Gitea.

### Gitea releases

Gitea repositories release through the shared workflows in
[`KofTwentyTwo/ci-workflows`](https://git.kof22.com/KofTwentyTwo/ci-workflows), called
from the repository's `.gitea/workflows/` on a protected `vX.Y.Z` tag and pinned by
full commit SHA or exact release tag ([`K22-CI-30`](ci-cd.md#release-pipelines)):

| Workflow | Ships | Registry |
| --- | --- | --- |
| `release-maven.yaml` | Maven artifacts (single module or reactor) | The owner's Gitea Maven registry; Maven Central where the project publishes there |
| `release-qqq-all.yaml` | Every QRun-IO QQQ module at one version, in dependency order | Gitea Maven registry; Maven Central |
| `release-node.yaml` | npm packages and Node applications | The owner's Gitea npm registry; npmjs where published there |
| `release-dotnet.yaml` | NuGet packages and .NET applications | The owner's Gitea NuGet registry; nuget.org where published there |
| `release-mobile.yaml` | Android AAB/APK and iOS IPA | Google Play and App Store Connect (through each store's signing), plus the Gitea release |

Every one of them follows the same draft-first sequence:

1. **Validate.** The tag is `vX.Y.Z` (or `vX.Y.Z-<pre>`), matches the build files'
   version, points at a commit of `main` or of the line's `release/X.Y` branch, and no
   release exists for it yet.
2. **Re-run the gates** ([`K22-CI-31`](ci-cd.md#release-pipelines)): build, tests,
   coverage, format, and the [portable security gates](ci-cd.md#portable-security-gates),
   without restoring any cache ([`K22-CI-15`](ci-cd.md#workflow-security)).
3. **Build** the artifacts with versioned file names ([`K22-REL-03`](#versioning)).
4. **Describe**: a CycloneDX 1.6 JSON SBOM per shipped artifact ([`K22-REL-06`](#integrity-and-provenance)),
   `SHA256SUMS` over every asset, and an in-toto SLSA provenance statement naming the
   repository, the commit, the tag, and the shared workflow and its pinned ref as the
   builder.
5. **Sign**: the provenance and the SBOM attestations are signed with cosign using the
   release signing key, which only the shared release jobs on protected tags can use
   ([`K22-CI-16`](ci-cd.md#workflow-security)); its public key is published in
   `KofTwentyTwo/ci-workflows` and quoted in the release notes.
6. **Draft** the Gitea release with the notes ([`K22-REL-02`](#versioning)) and upload
   every asset, `SHA256SUMS`, SBOM, and signed attestation bundle.
7. **Publish** to the package registry, then publish the draft. A failure at any step
   leaves the draft unpublished; it is deleted and the fix ships as a new version.

Claim **SLSA Build L2** for a Gitea release only when the shared workflow generates
and signs the provenance and the build meets the applicable SLSA requirements.
Runner registration alone does not establish a build level.
Build L3 additionally needs the signing key to be unreachable from any build step the
caller controls; it is claimed only once signing runs in a separate job that executes no
caller-supplied commands, and the release checklist records which level a release met.

## Distribution

**K22-REL-10 (MUST)** Official download and update channels (Gitea and GitHub releases,
package registries, update feeds, winget, Homebrew taps) are listed in the README, and every one
of them is served over HTTPS with authenticated transport.
*Why:* users must know which sources are genuine, and downloads must not be
interceptable. *Verified by:* review. *Maps to:* OSPS-BR-03.01, OSPS-BR-03.02.

**K22-REL-11 (MUST)** Publishing to registries uses trusted publishing (OIDC) where the
registry supports it; otherwise a token scoped to the project's packages, stored in the
protected `release` environment on GitHub, or an organization secret used only by the
shared release jobs on Gitea.
*Why:* no long-lived publishing credential to steal. *Verified by:*
[`K22-CI-16`](ci-cd.md#workflow-security).

### .NET packages

NuGet packages are released by the shared
[`release-nuget.yml`](../.github/workflows/release-nuget.yml) workflow, called from the
repository's tag workflow ([template](../templates/workflows/release-nuget.yml)). It
builds, tests, packs, writes a CycloneDX SBOM per package from its lock file, attests
provenance and SBOMs, and publishes the GitHub release. The template's `publish` job
then pushes to nuget.org.

nuget.org trusted publishing compares the OIDC token's `repository` and
`job_workflow_ref` claims with the policy. `job_workflow_ref` names the workflow file
that *defines the job*, so the push cannot run inside the reusable workflow (that file
lives in `KofTwentyTwo/standards`); it runs in the calling repository's own
`release.yml`, after verifying the packages' attestations. The policy is an owner
action, made once per repository on nuget.org (profile → Trusted Publishing):

| Field | Value |
| --- | --- |
| Repository Owner | `KofTwentyTwo` |
| Repository | the repository name, e.g. `AppKit` |
| Workflow File | `release.yml` (the calling workflow's file name) |
| Environment | `release` |

Then set the repository variable `NUGET_USER` to the nuget.org profile name. Until the
variable is set, the `publish` job is skipped and the release stays GitHub-only.

### Windows desktop applications

Windows apps are released by the shared
[`release-velopack.yml`](../.github/workflows/release-velopack.yml) workflow
([template](../templates/workflows/release-velopack.yml)), as described in the
[Windows reference architecture](../architecture/windows-desktop-app.md#6-build-and-release-pipeline).
It re-runs the gates, publishes the app unpackaged and self-contained (and an optional
single-file CLI), packs it with Velopack on the `stable` channel (or `dev` for a
prerelease tag), writes CycloneDX SBOMs of the published output, `SHA256SUMS`, and
provenance and SBOM attestations, and publishes the GitHub release that installed apps
update from.

| Asset | Name |
| --- | --- |
| Installer | `<app-id>-<channel>-Setup.exe` (fixed name per channel, listed in `SHA256SUMS`) |
| Portable build | `<app-id>-<channel>-Portable.zip` (fixed name, listed in `SHA256SUMS`) |
| Update packages | `<app-id>-<version>-<channel>-full.nupkg`, and `-delta.nupkg` after the first release on a channel |
| Update feed | `releases.<channel>.json` (this build's packages only) |
| CLI | `<app-id>-cli-<runtime>-<version>.zip` |
| SBOMs | `<app-id>-<version>.cdx.json`, `<app-id>-cli-<version>.cdx.json` |

Authenticode signing with Azure Trusted Signing (OIDC, `sign: true`) is built in and off
until exception [EX-0002](../exceptions/register.md#ex-0002) closes. The optional winget
update runs in the calling repository's workflow, because its token belongs to that
repository's `release` environment.

## Release process

**K22-REL-12 (MUST)** Each MINOR or MAJOR release has a release checklist (an issue made
from [`templates/release-checklist.md`](../templates/release-checklist.md)) completed
before tagging. It records: the conformance check result (`K22-SDLC-33`), the security
assessment (`K22-SEC-30`), the threat model review (`K22-SDLC-03`), open security
findings and their VEX statements (`K22-SEC-42`), and any mutation or fuzz testing
(`K22-TEST-11`, `K22-TEST-23`). PATCH releases need only the conformance check and scan
results.
*Why:* the decisions behind a release are written down where the next release can
see them. *Verified by:* the checklist issue linked from the release notes. *Maps to:*
OSPS-SA-03.01.

## Support and verification

**K22-REL-20 (MUST)** Each Product's `SECURITY.md` states which versions receive fixes
and for how long. The default policy is:

- the latest MINOR of the latest MAJOR receives all fixes;
- when a new MAJOR is released, the previous MAJOR's last MINOR receives security fixes
  for 6 months;
- a MINOR line the maintainer designates as **long-term support (LTS)** follows the
  LTS policy below;
- everything else is unsupported, and the `SECURITY.md` says so.

**LTS policy.** A Product MAY designate a MINOR line, for example `4.3.x`, as LTS. An LTS
line:

1. is maintained on a `release/X.Y` branch (`release/4.3`) cut from its `vX.Y.0` tag and
   protected like `main` ([`K22-REPO-20`](repository.md#branch-and-tag-protection));
2. is supported for **12 months** from the date of its `vX.Y.0` release; the end date is
   written in `SECURITY.md` when the line is designated and never shortened;
3. receives **bug fixes and security (CVE) patches only**, released as PATCH versions
   `vX.Y.Z` tagged on `release/X.Y`: no new features, and **zero breaking changes** (no
   removed or changed public API, configuration, data format, or documented behavior;
   dependency upgrades stay within compatible versions unless a CVE fix requires
   otherwise, which the release notes then explain);
4. takes fixes from `main` first, cherry-picked with `git cherry-pick -x` so the origin
   stays traceable; a fix that applies only to the LTS line goes to `release/X.Y`
   directly through a pull request;
5. meets the CVE remediation times of [`K22-SEC-41`](../policies/security-program.md#vulnerability-management)
   for the whole support window, and every PATCH runs the same gates and shared release
   workflow as a release from `main`;
6. at its end date, stops receiving releases; `SECURITY.md` moves it to the unsupported
   list and its branch stays protected and read-only.

`SECURITY.md` lists each supported line with its branch and end date (see the
[template](../templates/repo/SECURITY.md)).
*Why:* users need to know whether staying on their version is safe, and an LTS line
must be safe to take updates from without re-testing for breakage. *Verified by:*
conformance checker (`SECURITY.md` sections); review of the release notes and the
`release/X.Y` history. *Maps to:* OSPS-DO-04.01, OSPS-DO-05.01.

**K22-REL-21 (MUST)** Each Product's README links to verification instructions that let a
user confirm both the integrity and the origin of a download:

### Verifying a release

```powershell
# Gitea releases (git.kof22.com):
# 1. Integrity: the file matches the published checksum
sha256sum --check --ignore-missing SHA256SUMS

# 2. Origin: provenance signed by the KofTwentyTwo release key (cosign.pub from
#    KofTwentyTwo/ci-workflows, also quoted in the release notes)
cosign verify-blob-attestation --key cosign.pub --type slsaprovenance `
  --bundle MyLib-1.2.3.jar.sigstore.json MyLib-1.2.3.jar
```

```powershell
# GitHub releases:
# 1. Integrity: the file matches the published checksum
sha256sum --check --ignore-missing SHA256SUMS            # Linux / macOS
(Get-FileHash .\MyApp-1.2.3-Setup.exe -Algorithm SHA256).Hash   # Windows; compare to SHA256SUMS

# 2. Origin: built by KofTwentyTwo's release workflow from this repository
gh attestation verify .\MyApp-1.2.3-Setup.exe --repo KofTwentyTwo/MyApp `
  --signer-repo KofTwentyTwo/standards

# 3. Publisher (Windows): Authenticode signature
Get-AuthenticodeSignature .\MyApp-1.2.3-Setup.exe | Format-List Status, SignerCertificate
```

*Why:* a checksum alone proves only that the file matches what was published; the
attestation proves who built it and how. *Verified by:* conformance checker (README
link). *Maps to:* OSPS-DO-03.01, OSPS-DO-03.02.
