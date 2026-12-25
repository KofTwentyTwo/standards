# Core

These rules apply to every KofTwentyTwo repository. Everything else in the standards adds detail to one of them.

## Where these apply

A repository's `origin` decides whose rules it follows:

| `origin` is on | Follow |
| --- | --- |
| `git.kof22.com`, or the same owners on GitHub | These standards |
| Any other server or owner | That company's own standards, whoever owns the company |

Another company's work uses that company's accounts, keys, machines, pipelines and tickets. Nothing crosses
over: no code, data, secrets or agent sessions. If that company has written nothing about something, ask
James. Don't fill the gap from here.

## Levels

Each repository names its level in `AGENTS.md`. Each level includes the ones above it.

| Level | What it covers | What it adds |
| --- | --- | --- |
| **Everything** | Any repository, experiments included | This page, the code pages, hardware pages where they apply |
| **Runs for people** | Deployed services, infrastructure, apps in daily use | Coverage gates, backups, monitoring, a threat model where there are logins, money or personal data |
| **Installed by others** | Published libraries, downloadable apps, open source products | [Releases](practice/releases.md), `SECURITY.md`, user documentation |

## Changing things

1. Every change is a branch and a pull request. Nothing is pushed to `main`. Personal notes and
   dotfiles are the only exception.
2. A pull request merges only when the build, tests, linters, secret scan and dependency scan pass.
3. A pull request does one thing. Aim for under 400 changed lines.
4. A bug fix includes a test that fails without the fix.
5. A model from a different provider than the author reviews every pull request. James reads the
   code himself when the change is [high risk](practice/changes.md#risk).
6. Every repository is [set up the same way](practice/repositories.md) and has a pipeline from its first
   commit, [made from the shared workflows](practice/pipelines.md). Nobody builds one from scratch.
7. Before every merge, the README of each project touched is read and still true, and the CHANGELOG has a
   line for anything a user would notice.

## Code

1. All code looks like James wrote it: the [house style](code/README.md), whoever or whatever typed it.
2. Comments explain the code to a person who opens the file years from now. They never mention the
   task, the pull request, these standards or the agent that wrote them.
3. Every source file starts with the repository's license header. Every type and method has a header
   comment. Every comment sits in a [box](code/README.md#comments).
4. The formatter and linters run with the settings from [`configs/`](configs). Warnings are errors.
5. Make the smallest change that does the job properly. No unused options, no code kept "just in case".

## Safety

1. Secrets never appear in Git, prompts, logs, tickets or command lines. A leaked secret is revoked
   first and discussed second.
2. Add a dependency only when the platform can't reasonably do the job. Every version is locked.
3. Check input where it enters. Never build a query or a command by joining strings.
4. Infrastructure changes only through code. Nothing is adjusted by hand and written down later.
5. Anything that can't be recreated is backed up somewhere else, and a restore is tried every year.

## Agents

1. An agent may branch, commit, push its branch and open a pull request without asking.
2. An agent never merges, releases, deploys, changes settings or permissions, or deletes data. The
   merge bot may merge low-risk pull requests once the checks and the review pass.
3. An agent uses its own identity and keys, never a person's.
4. An agent runs its commands in bash, never zsh.
5. An agent reports what it ran, what failed and what it did not check.

## Written down

1. Every repository, and every sub-project in it, has a [`README.md`](practice/writing.md#readme) with the
   same parts in the same order.
2. Every repository has a [`CHANGELOG.md`](practice/writing.md#changelog) and an `AGENTS.md` of 40 lines at
   most.
3. A decision that would be costly to undo gets a one-page record in `docs/adr/`.

## Doing it differently

A repository may differ from any rule except the one on secrets. Add one line under `Differences` in
its `AGENTS.md` with the rule and the reason. Merging the pull request is the approval. When the
reason stops being true, delete the line.
