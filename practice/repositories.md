# Repositories

Every repository is set up the same way, on the day it is created, and checked every week after that. The
forge settings here are KofTwentyTwo's; [another company](companies.md) lists what it does differently.

## Where it lives

- Gitea is home. New repositories are created there, and `origin` points there.
- GitHub is for mirrors and for the few projects that must live there. A mirror is pushed by Gitea and by
  nobody else. Its website field points home, and its issues, wiki and actions are off.
- One product or library per repository. Use lower case with dashes. For a product split across
  repositories, follow [Combining repositories](monorepos.md).

## Files

| File | Needed when | Starts from |
| --- | --- | --- |
| `README.md` | Always, and in every [sub-project](writing.md#readme) | [Template](../templates/repo/README.md) |
| `CHANGELOG.md` | Always | [Template](../templates/repo/CHANGELOG.md) |
| `AGENTS.md`, `CLAUDE.md` | Always | [Template](../templates/repo/AGENTS.md) |
| `.gitignore`, `.gitattributes`, `.editorconfig` | Always | [Template](../templates/repo), [settings](../configs/editorconfig/.editorconfig) |
| `.pre-commit-config.yaml`, `.gitleaks.toml` | Always | [Hooks](../configs/pre-commit/.pre-commit-config.yaml), [secrets](../configs/security/.gitleaks.toml) |
| `.gitea/workflows/` | Always | [Pipelines](pipelines.md) |
| `.gitea/PULL_REQUEST_TEMPLATE.md` | Always | [Template](../templates/repo/.gitea/PULL_REQUEST_TEMPLATE.md) |
| `renovate.json` | It has dependencies | [Template](../templates/repo/renovate.json) |
| `t3.json` | Agents work in it | [Template](../templates/repo/t3.json) |
| `LICENSE`, `SECURITY.md` | Others install it | [Template](../templates/repo/SECURITY.md) |

Never in Git: secrets, keys, saved infrastructure state, build output, packages, or anything over 1 MB
that a tool can make again. Large media goes in Git LFS.

## Settings

| Setting | Gitea | GitHub |
| --- | --- | --- |
| Default branch | `main` | `main` |
| Direct push to `main` | Off, for everyone | Ruleset requires a pull request, nobody bypasses it |
| Force push, deleting `main` | Off | Blocked by the ruleset |
| Checks before merge | Required, listed by name | Required, listed by name |
| Branch up to date before merge | Required | Required |
| Signed commits | Required | Required |
| Who may merge | The merge bot and agents | The merge bot and agents |
| Administrators skip the rules | Blocked | Nobody on the bypass list |
| Merge style | Squash only | Squash only |
| Branch after merge | Deleted | Deleted |
| `v*` tags | Protected, for named accounts | Protected by a ruleset, for named accounts |
| Issues | On | On, off for a mirror |
| Wiki and projects | Off | Off |
| Actions | On, read-only by default | On, read-only by default, can't approve |
| Secrets | On the organization, never the repository | In a protected environment, never the repository |
| Secret scanning | In the pipeline | On, with push protection |
| Private vulnerability reports | `SECURITY.md` gives the address | On |
| Description and topics | Filled in | Filled in |

List each job of the repository's own pipeline as required. The [common checks](pipelines.md#every-repository-without-copying-anything)
are required by the forge itself. A renamed job needs the list changed at the same time, or nothing can
merge.

When James approves a KofTwentyTwo project, use [assigned forge access](access.md#names)
to create and configure its private Gitea repository directly. No infrastructure request
is needed. Use the forge API for repository settings.

1. Confirm the organization and name. Create an empty private repository without automatic
   initialization. Record its ID. Verify the ID, owner and privacy before the first push
   and whenever resuming interrupted setup. Stop on a mismatch.
2. Restrict writes to setup. Check runner scope, read-only build access and secret isolation.
   With no base for a pull request, push the independently reviewed, signed first commit
   with shared CI to a setup branch. Review and sign any fixes. Run all required checks there.
3. Use the forge API to create `main` once from the exact reviewed, passing commit ID.
   Immediately protect it and make it the default. Never replace a branch or relax a rule.
   If setup fails, keep access restricted and resume from the verified state.
4. Verify privacy, default commit, branch and tag rules, required checks and permissions.
   Never grant yourself access or bypass a check. Test branch writes, merge, dispatch,
   approval and retry separately. All later changes require pull requests.

Creating a repository does not authorize releases. [Release enrollment](releases.md#making-one)
requires James's approval recorded outside the agent's control.

Use the infrastructure repository for public repositories, later settings changes and steps
outside assigned access. A protected job applies the reviewed plan and verifies the result.

## Checked, always

- **On every push,** to every repository, the forge runs [`tools/check.py`](../tools/check.py): files, README,
  CHANGELOG, platform guide, pipeline, headers and comments.
- **Every week,** [`tools/audit.py`](../tools/audit.py) looks at every repository on Gitea and,
  with `--mirrors`, on GitHub. It
  compares the settings above, runs the same file checks on `main`, and reports a failing `main`. That is
  how a repository with no pipeline gets noticed.
- The audit runs from a private repository, because it lists weaknesses. It uses a read-only token, and
  its report replaces the body of one open issue.
- A finding is fixed, or allowed by a line in that repository's `AGENTS.md`, within a week.

## Cross-platform apps

Declare `App: cross-platform` on its own line in `AGENTS.md` from the first target.
The `platforms` check looks for the instruction to read `practice/cross-platform-apps.md`,
a filled-in [guide](../templates/platforms.md) at `docs/platforms.md` and a
`[Platforms](docs/platforms.md)` link in the root README.

A new port can catch a missed declaration. The checker looks under `windows/`, `macos/`,
`ios/` and `linux/` at the root or under `app/` for C# projects, Swift packages, Xcode projects
and CMake lists. With at least two targets it asks for the declaration when a target is added
relative to the base branch or a guide is present on either branch. Other layouts need the
explicit declaration. Reviewers check the guide against the real interfaces and tests.

## Retiring one

Say so at the top of the README, with what replaces it. Release anything still unreleased, close the
issues, then archive it. An experiment nobody has touched for a year is archived too.
