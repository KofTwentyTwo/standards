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

A change is ready when the reviewed branch is pushed, the pull request is open, every finding is
resolved and every check is green.

## Risk

Two questions decide the level: **can it hurt someone, and can it be undone?** The rules decide, not the
author. A change that fits two levels takes the higher one.

| Level | What it is | What it needs, besides green checks |
| --- | --- | --- |
| **Low** | Documents and tests. Small updates to locked dependencies. A pipeline copied from a template. Any change to a repository nobody depends on | One review, by a model from another provider |
| **Medium** | Ordinary features and fixes, and new tools used only for development | The same, and the pull request says how it was tried |
| **High** | Sign-in and permissions, money, migrations and stored data, infrastructure, shared workflows, new dependencies in what ships, agent settings, or a break for other people | A second review, by the third provider. The pull request says how to undo the change |

- The merge bot, or the authoring agent where there is no bot, merges only after the required reviews,
  with no open findings, green checks and an up-to-date branch.
- When merging deploys, whoever merged it watches the deploy and reverts it if it goes wrong.
- Over 400 changed lines or 15 files, split it. If it can't be split, it goes up a level.
- Keep the high-risk part of a change in its own small pull request, so the rest doesn't wait with it.

## Review

Get independent review before every commit, including CI fixes. Verify clearance before every
push, including commands that send commits to open a pull request. Review incoming Renovate and
contributor changes before merge. Apply the same rules to any updates we make.

1. Stage only the intended files. Record the base commit and staged tree (`git write-tree`).
   Run local checks and isolate untrusted changes from secrets.
2. Use a separate agent on a different model from another provider, independent of all authors,
   including workers. For [high risk](#risk), add a second reviewer from a third provider and a
   rollback plan. Use only approved accounts.
3. Give each reviewer the request, full staged diff including new files, complete proposed pull
   request diff, instructions, READMEs, relevant standards and test results. Reviewers check
   behavior, tests, security, style and documentation. They report findings or clearance without
   editing, committing or delegating.
4. Fix material issues or rebut them with evidence. Separate optional suggestions. Rerun checks
   after edits. Send edits, conflict resolutions and disputes back to all reviewers with earlier
   findings and responses, even if a dispute leaves the diff unchanged.
5. Allow at most three rounds per change across all commits and pushes. One round covers all
   reviewers. A base-only update with an identical patch needs fresh confirmation from each
   reviewer without spending a round. If review is unavailable or blocked at the limit, stop,
   open one [`needs-james` issue](agents.md#asking-james) and continue independent work.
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
