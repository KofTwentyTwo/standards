# Changes

How a change gets from an idea to `main`. Branches, risk and who merges are KofTwentyTwo's answers;
[another company](companies.md) has its own.

## Branches and commits

- Gitea is the home of every repository. GitHub is a mirror, or a place to publish, and nobody pushes
  to a mirror by hand.
- Branch from `main` as `<type>/<short-name>`, for example `fix/label-date`. Types are `feat`, `fix`,
  `docs`, `test`, `refactor`, `perf`, `build`, `ci` and `chore`.
- Commit messages and pull request titles use the same types: `fix(labels): rebuild labels after a day`.
  Add `!` when the change breaks someone.
- Commits are signed. An agent signs with its own machine's key and adds a `Co-Authored-By` line naming
  the model.
- Require sign-off lines (`git commit -s`) only in repositories where outsiders contribute.
- Pull requests are squashed. History on `main` is never rewritten; a bad change is reverted.

## Pull requests

Say what changed, why, and how it was checked. Add a screenshot when a screen changes. Name anything
that was not checked. The branch is up to date with `main` before it merges.

Every pull request leaves the [README](writing.md#readme) true and the [CHANGELOG](writing.md#changelog)
complete, for every project it touches.

A change is ready when the reviewed branch is pushed, the pull request is open, every material
finding is resolved and every check is green.

## Risk

Two questions decide the level: **can it hurt someone, and can it be undone?** The rules decide, not the
author. A change that fits two levels takes the higher one.

| Level | What it is | What it needs, besides green checks |
| --- | --- | --- |
| **Low** | Documents and tests. Small updates to locked dependencies. A pipeline copied from a template. Any change to a repository nobody depends on | One review, by a model from another provider |
| **Medium** | Ordinary features and fixes, and new tools used only for development | The same, and the pull request says how it was tried |
| **High** | Sign-in and permissions, money, migrations and stored data, infrastructure, shared workflows, new dependencies in what ships, agent settings, or a break for other people | A second review, by the third provider. The pull request says how to undo the change |

- The merge bot, or the authoring agent where there is no bot, merges only after the required reviews,
  with no open material findings, green checks and an up-to-date branch.
- When merging deploys, whoever merged it watches the deploy and reverts it if it goes wrong.
- Aim to split work over 400 changed lines or 15 files so reviews stay focused. Size alone does not
  make a low- or medium-risk change high risk.
- Keep the high-risk part of a change in its own small pull request, so the rest doesn't wait with it.
- Never fold unrelated chores, such as dev-only dependency updates, into an open release pull request
  waiting on checks or merge.

## Review

Get independent review before every commit, including CI fixes. Verify clearance before every
push, including commands that send commits to open a pull request. Review incoming Renovate and
contributor changes before merge. Apply the same rules to any updates we make.

1. Stage only the intended files. Record the base commit and staged tree (`git write-tree`).
   Run local checks and isolate untrusted changes from secrets.
2. Use a separate agent on a different model from another provider, independent of all authors,
   including workers. For [high risk](#risk), add a second reviewer from a third provider and a
   rollback plan. Use only approved accounts.
3. Give each reviewer the request, full staged and pull request diffs including new files,
   instructions, READMEs, relevant standards and test results. Once a reviewer has completed
   a full-diff review with findings recorded, subsequent rounds and follow-up reviews (CI fixes,
   review fixes and conflict resolution) scope to the incremental diff, prior material findings
   and any unchanged code the increment affects, rather than re-auditing unrelated files.
   Require full review if prior coverage was incomplete, the base changed the patch, the risk
   level rose or a reviewer is newly required. Reviewers check behavior, tests, security and
   documentation, reporting blocking defects separately from optional polish without editing,
   committing or delegating.
4. Among review findings, only material defects (correctness bugs, security vulnerabilities,
   data loss, broken builds or tests, or policy violations) block commit, push or merge. Log
   optional polish, style nits and minor copy or UX ideas as follow-up issues instead of holding
   up a release. Fix material issues or rebut them with evidence, rerun affected checks, and
   return edits, conflict resolutions and disputes (including unchanged rebuttals) to every
   required reviewer with earlier findings and responses. Automated forge reviewers follow the
   same rules: block only on material defects, report polish as advisory notes, and scope
   follow-up pushes on the same base to the incremental diff and prior material findings only
   after a completed full-diff review.
5. Allow at most three rounds per review cycle. A cycle runs from the first review of a change
   until every required reviewer clears it; new findings raised during that cycle count toward
   the same limit. A CI failure or finding raised after clearance starts a new cycle. One round
   covers all reviewers. A base-only update with an identical patch needs fresh confirmation
   from every required reviewer without spending a round. If review is unavailable or material
   findings remain after three rounds, stop, open one [`needs-james` issue](agents.md#asking-james)
   and continue independent work.
6. Immediately before committing, verify that the base and staged tree match what every required
   reviewer accepted. Push only that work. Record the base, tree, author and reviewer models and
   providers, rounds, findings, resolutions and checks in the task and pull request.
7. Before merging, verify the actual pull request diff and current head against the clearance.
   Missing review, unresolved material findings, missing approvals or failing checks block merge.

## Checks

Every repository has a pipeline made from the [shared workflows](pipelines.md). It builds, tests, formats
and lints with the same commands a person runs, checks the standards, and scans for secrets, vulnerable
and malicious dependencies. High and critical findings block when a fix exists.

A failing check is fixed, not skipped. A test that fails now and then is fixed or removed that week.

Shared workflows start with read-only permissions. Outside actions are pinned to a full commit and images
to a digest. Code from outside contributors never runs with secrets. Text from a pull request or an issue
reaches a script only through an environment variable.

## Dependencies

- Before adding one, check that it is maintained, that it is the real package and not a look-alike, and
  that its license is permissive: MIT, Apache, BSD, ISC, Zlib, or unmodified MPL. Anything else in
  something that ships needs a line under `Differences`.
- Say in the pull request why the platform or an existing dependency wasn't enough.
- Versions are exact and the lock file is committed. CI installs from the lock file only.
- Renovate opens updates weekly: small ones grouped after a week's wait, major ones alone. Security
  fixes come immediately.
- Remove dependencies nothing uses.
