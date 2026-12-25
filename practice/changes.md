# Changes

How a change gets from an idea to `main`.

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

A change is done when the branch is pushed, the pull request is open and every check is green. Work
that exists on one machine only is not done.

## Risk

The rules decide the level, not the author. A change that fits two levels takes the higher one.

| Level | What it is | Who merges |
| --- | --- | --- |
| **Low** | Documentation, tests, small changes to a repository that nothing depends on | The merge bot, after the checks and the review pass |
| **Medium** | Ordinary features and fixes, or more than 400 changed lines or 15 files | James, from the summary, the tests and the review |
| **High** | Sign-in and permissions, money, migrations and stored data, infrastructure, CI, releases, new dependencies, agent settings | James, after reading the code |

Infrastructure repositories never merge automatically. Turn the merge bot on for a repository only
after three weeks in which it labels pull requests without merging them, and its labels were right.

## Review

- The reviewer is a model from a different provider than the author. It gets the diff, `AGENTS.md`, the
  README of every project touched, the house style and the language page.
- It looks for wrong behavior first, then missing tests, then security, then style. It also asks
  whether every comment would make sense to someone who never saw the pull request, which README sentences
  are now wrong, and whether a user would notice something the CHANGELOG leaves out.
- Every finding is fixed or answered. After three rounds, stop and ask James.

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
