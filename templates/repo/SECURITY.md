# Security Policy

## Reporting a vulnerability

**Do not open a public issue for a security problem**, on Gitea or on GitHub.

Report it privately through one channel, whichever applies to this repository (delete
the other paragraph):

- **Gitea-hosted with a GitHub mirror, or GitHub-hosted:** use GitHub's
  [private vulnerability reporting](https://github.com/{{OWNER}}/{{REPO}}/security/advisories/new)
  (the repository's **Security** tab, then **Report a vulnerability**).
- **Gitea-only (git.kof22.com):** Gitea has no private advisory feature, so e-mail the
  security contact below at {{SECURITY_CONTACT_EMAIL}} with the subject
  `[security] {{REPO}}`. Encrypt it if you can; ask for a key in a first, content-free
  message.

Security contact: **{{SECURITY_CONTACT_NAME}}** ([@{{SECURITY_CONTACT_HANDLE}}](https://git.kof22.com/{{SECURITY_CONTACT_HANDLE}})),
maintainer.

Please include the affected version, how to reproduce it, and the impact you see.

## What to expect

KofTwentyTwo follows coordinated vulnerability disclosure. Timeframes are counted
from the day the report arrives and come from the
[KofTwentyTwo security program](https://git.kof22.com/KofTwentyTwo/standards/src/branch/main/policies/security-program.md):

| Step | Target |
| --- | --- |
| Acknowledge the report | 7 days |
| Assess it: confirm or reject, with a severity | 14 days |
| Release a fix for a CRITICAL vulnerability | 7 days |
| Release a fix for a HIGH vulnerability | 30 days |
| Release a fix for a MEDIUM vulnerability | 90 days |
| Release a fix for a LOW vulnerability | The next release |
| Publish the advisory (release notes and, where available, a GitHub Security Advisory; CVE where applicable) | When the fix ships, or 90 days after the report, whichever comes first |

These targets apply to every supported line below, including LTS lines, for their whole
support window.

Reporters are credited in the advisory unless they ask not to be.

## Supported versions

Releases follow the [KofTwentyTwo release standard](https://git.kof22.com/KofTwentyTwo/standards/src/branch/main/standards/releases.md#support-and-verification)
(`K22-REL-20`). Keep one row per supported line and move a line to *Unsupported* on its
end date.

| Version | Branch | Support | Ends |
| --- | --- | --- | --- |
| {{LATEST_MAJOR_MINOR}}.x | `main` | All fixes (latest release) | When {{NEXT_MINOR}} is released |
| {{LTS_MAJOR_MINOR}}.x (LTS) | `release/{{LTS_MAJOR_MINOR}}` | Bug fixes and security (CVE) patches only; no breaking changes | {{LTS_END_DATE}} (12 months after `v{{LTS_MAJOR_MINOR}}.0`) |
| {{PREVIOUS_MAJOR}}.x | `release/{{PREVIOUS_MAJOR_MINOR}}` | Security fixes only, after a new MAJOR | {{PREVIOUS_MAJOR_END_DATE}} (6 months after the new MAJOR) |
| Older | | Unsupported; upgrade to a supported line | |

Delete the LTS or previous-MAJOR row if the repository has no such line.

### Long-term support (LTS) lines

A MINOR line marked *LTS* above is maintained on its `release/X.Y` branch for
**12 months** from its `vX.Y.0` release, and its end date is never shortened. During
that window it receives:

- **bug fixes and security (CVE) patches only**, as PATCH releases (`vX.Y.Z`) tagged on
  `release/X.Y`;
- **no new features and zero breaking changes**: no removed or changed public API,
  configuration, data format, or documented behavior. Dependency upgrades stay within
  compatible versions unless a CVE fix requires otherwise; the release notes then say
  why and what to check.

Fixes land on `main` first and are cherry-picked to `release/X.Y` (`git cherry-pick -x`).
Every LTS PATCH runs the same CI gates and shared release workflow as a release from
`main`, with checksums, SBOMs, and signed provenance. After the end date the line is
unsupported: upgrade to the latest release or to a newer LTS line.

## Published vulnerabilities

Fixed vulnerabilities are listed in the release notes of the fixing release on
[git.kof22.com](https://git.kof22.com/{{OWNER}}/{{REPO}}/releases) and, where the
repository is on GitHub, as
[GitHub Security Advisories](https://github.com/{{OWNER}}/{{REPO}}/security/advisories).
