# Pipelines

Every repository has a pipeline from its first commit, and no repository invents its own. That holds at
every company. The rest of this page is how KofTwentyTwo does it; [another company](companies.md) uses the
shared pipelines it already has.

## The rules

1. Copy the files for your kind of repository from the table. Fill in the commands. That's the whole job.
2. Every job calls a shared workflow from `KofTwentyTwo/ci-workflows`. A repository's own files hold no
   `steps:`.
3. If the shared workflow can't do something, add it **there**, by pull request, then call it. The next
   repository gets it for free.
4. Build workflows are called at `@v1`. Release workflows are pinned to a full commit.
5. The pipeline runs the same commands a person runs, from `AGENTS.md`.
6. CircleCI and GitHub Actions are retired. Moving a repository to Gitea means moving its pipeline too.

## Every repository, without copying anything

The forge runs these on every push to every repository, new ones included. They live in one file,
`every-repository.yaml`, in `ci-workflows`. No repository can leave them out.

| Job | What it checks |
| --- | --- |
| `gates` | Commit titles, and no build output in Git |
| `standards` | Files, README, CHANGELOG, platform guide, pipeline, headers and comments |
| `security` | Secrets in the whole history, vulnerable and malicious dependencies, workflow files |

Between pushes, Renovate watches for new vulnerabilities and opens the fix.

A repository adds only the part that is its own: how to build, test, release and deploy it.

## Pick your kind

| Kind | Copy | Build uses | Release or deploy uses |
| --- | --- | --- | --- |
| Java library, qbit | [java-library](../templates/pipelines/java-library) | `maven` | `release-maven`; the QQQ family uses `release-qqq-all` |
| Java service | [java-service](../templates/pipelines/java-service) | `container` | `container`, then GitOps |
| Kotlin library, IntelliJ plugin | [gradle](../templates/pipelines/gradle) | `gradle` | `gradle`, on a tag |
| Android app | [android](../templates/pipelines/android) | `android` | `release-mobile` |
| iPhone and iPad app | [ios](../templates/pipelines/ios) | `macos` | `release-mobile` |
| Mac app or tool | [mac](../templates/pipelines/mac) | `macos` | `macos`, on a tag |
| Windows app | [windows-app](../templates/pipelines/windows-app) | `windows` | `release-windows` |
| .NET library | [dotnet-library](../templates/pipelines/dotnet-library) | `windows` | `release-dotnet` |
| TypeScript library or tool | [node-library](../templates/pipelines/node-library) | `node` | `release-node` |
| Website or web app | [web-app](../templates/pipelines/web-app) | `node`, then `container` | `container`, then GitOps |
| Python | [python](../templates/pipelines/python) | `node`, with `uv` on | `node`, on a tag |
| Go | [go](../templates/pipelines/go) | `go` | `go`, on a tag |
| Rust | [rust](../templates/pipelines/rust) | `rust` | Build checks only |
| OpenTofu, Ansible | [infrastructure](../templates/pipelines/infrastructure) | `lint` | The pipeline applies the merged plan |
| Kubernetes, GitOps | [gitops](../templates/pipelines/gitops) | `manifests` | The cluster follows `main` |
| Documents, notes, settings | [documents](../templates/pipelines/documents) | `lint` | Nothing |

All iOS and macOS jobs, including [publication](releases.md#making-one), run on the
[designated shared Mac](access.md#machines). Keep the same destination when retrying.

C and C++ use the row for the platform they ship on. For [cross-platform apps](cross-platform-apps.md),
give each platform's workflow files distinct names. Keep their triggers and permissions separate.
Run commands from the matching folder. Coordinate tag jobs so only one publishes the product release.
Add missing coordination to the shared workflows before publishing.

Use the Rust template once `rust.yaml` is in `v1`. For a trial, pin the reviewed workflow commit.
Follow the [Rust setup](../code/rust.md) with 1.101.0 at the repository root. Each branch push
requires 90% line coverage overall and on changed lines, with no overall drop. Review mutation
results in the job log.

**Not built yet:** Linux desktop, Nix and hardware (KiCad). The first project adds the shared
workflow, a template and a row here. Meanwhile use `documents` for that part, record the gap under
`Differences` and keep all existing checks. Run the platform checks locally. Documentation checks
alone never qualify a package for release.

## From a change to people

| When | Libraries and apps | Services and websites |
| --- | --- | --- |
| A push to a branch | Build, test, check | Build, test, check, build the image |
| A merge to `main` | Same again | Push the image, update the GitOps repository, deploy |
| A `v*` tag | Build again from nothing, sign, publish | Not needed; the image is the version |

- Test the exact thing that ships. Build it once, and promote that. Qualify each target with a
  clean build, native and integration tests, scans, a publishing rehearsal with isolated fixtures
  and recovery checks. Report skipped work separately.
- Deploy approved services on merge. Verify the running digest, health and smoke tests through
  the protected workflow. Return the revision and results to the agent.
- A failed deploy goes back to the previous image by reverting the GitOps change.
- A failing `main` is fixed before anything else merges.
- Aim for an answer in 10 minutes. Cache dependencies in builds, never in releases.
- Resolve Maven Central downloads through the company mirror in builds, scans and container stages.
  Keep private repositories separate. Check a clean cache with direct Central access blocked.

QQQ libraries still release from `develop` and `release/` branches, which `maven` handles. They say so
under `Differences`.

## Changing a shared workflow

- `main` in `ci-workflows` is the most protected branch there is. Whoever can write to it can run code in
  every repository, with that repository's secrets. Every change to it is high risk.
- Try it from a real repository first, by calling your branch.
- An input is added, never renamed or removed, within `v1`.
- **Move the `v1` tag when it merges.** A workflow that isn't in `v1` doesn't exist for anyone who follows
  this page.
