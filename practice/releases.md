# Releases

For anything other people install: libraries, packages, apps, images. A service that only runs here
follows the versions and support rules only if someone depends on its API.

## Versions

- Use semantic versions, tagged `v1.4.0` on `main`. The tag is the only place the version is decided.
- A breaking change is a new major version, and the notes say how to move.
- `v1.4.0-beta.1` is a prerelease and goes only to people who asked for those.
- A version is never reused, moved or replaced. A bad release is followed by a better one.

## Making one

1. Fill in the [release checklist](../templates/release.md) for a major or minor version. A patch needs
   only green checks.
2. Verify the release decision. James can approve one release or enroll a repository and channel
   in advance for development builds, prereleases or patches. Minor versions require explicit
   enrollment for minors. Major versions and breaking changes always need a separate decision.
   With no matching current approval, stop before tagging. When authorized as a release operator,
   the company's agent account signs and pushes the approved release tag with its own SSH key
   (triggering tag-based release workflows or dispatching the protected release workflow); otherwise
   it requests the protected tag. Release approval variables select an already approved release and
   are never evidence of approval; operator access never replaces James's approval.
3. The shared release workflow does the rest: runs every check again without caches, builds, signs,
   drafts the release with all of its files, then publishes.
4. Verify the published version, checksums, signatures and installation. Follow the recovery plan
   on failure. Keep published version tags immutable.

Keep the approval outside the candidate's control. The protected workflow must independently
verify the repository, channel, version, reviewed commit, current checks and approval scope
before issuing credentials. Reject stale, revoked or ambiguous requests. Test the entire path
with isolated fixtures and publication disabled before enabling a channel.

Use only the [designated shared Mac](access.md#machines) for iOS and macOS builds, signing,
notarization, uploads and publication. Use its protected release job for the approved tag.
Never build or publish in a personal session. Other platforms still exclude personal machines.

## What a release contains

- File names with the version in them, and `SHA256SUMS` over all of them.
- Notes a user can act on, taken from that version's part of the [CHANGELOG](writing.md#changelog).
- A list of what is inside each file (a CycloneDX SBOM).
- A signed statement of which commit and workflow built it.
- The platform's own signature:

| Kind | Signed with |
| --- | --- |
| Windows programs and installers | Azure Trusted Signing, with a timestamp |
| Linux desktop | Signed repository metadata covering package hashes, or a detached signature for direct downloads. Publish verification instructions and the signing key fingerprint |
| Mac apps | Developer ID, notarized and stapled |
| iPhone and Android apps | The store's signing |
| Container images | Sigstore |
| Maven, npm and NuGet packages | The registry's trusted publishing where it has it |

The README shows how to check a download.

## Support

- The newest version gets every fix. The last version before a new major gets security fixes for six
  months.
- A version marked long-term gets bug and security fixes for twelve months from its release, on a
  `release/4.3` branch, with nothing new and nothing broken. Fix `main` first, then copy the fix over.
- `SECURITY.md` lists what is supported and until when.
- Give 90 days' notice before stopping. Archive the repository, don't delete it, and point to what
  replaces it.

## Reported vulnerabilities

- `SECURITY.md` gives a private way to report one. Answer within 7 days and give a first opinion
  within 14.
- Fix it within the times on the [security page](security.md#fixing-vulnerabilities).
- Publish an advisory with the fix: who is affected, which version fixes it, and thanks to the reporter.
  Request a CVE.
- If it is already being used against people, tell users within 72 hours, even without a fix.
