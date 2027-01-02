# Core

These rules apply to every repository, at every company James builds for. Everything else in the standards
adds detail to one of them.

## Where these apply

| Shared, the same everywhere | Each company's own |
| --- | --- |
| How code is written, commented and tested | Forge, branches, tickets, approvals, who merges |
| READMEs, changelogs and decisions | Pipelines, and who deploys |
| How an agent works and reports | Accounts, keys, secrets, machines, approved tools |
| Safety | Laws, contracts and policies it must meet |

1. A repository's `origin` decides which company it belongs to.
2. For KofTwentyTwo, these pages are the whole answer. Every other company has a page of its own,
   `COMPANY.md`, [in its own standards repository](practice/companies.md).
3. The company's page wins. It can be stricter about anything, and looser about anything except secrets.
4. If it says nothing about something in the left column, follow these pages. If it says nothing about
   something on the right, ask. Never fill that gap from another company.
5. Keep each company's code, data, secrets, accounts, agent hosts and sessions separate. Only the
   [designated Apple hardware](practice/access.md#machines) may be shared across companies.

## Levels

Each repository names its level in `AGENTS.md`. Each level includes the ones above it.

| Level | What it covers | What it adds |
| --- | --- | --- |
| **Everything** | Any repository, experiments included | This page, the code pages, hardware pages where they apply |
| **Runs for people** | Deployed services, infrastructure, apps in daily use | Coverage gates, backups, monitoring, a threat model where there are logins, money or personal data |
| **Installed by others** | Published libraries, downloadable apps, open source products | [Releases](practice/releases.md), `SECURITY.md`, user documentation |

## Changing things

1. Every change uses a branch and a pull request, except personal notes, dotfiles and the
   [initial setup of a private KofTwentyTwo repository](practice/repositories.md#settings).
   Nothing is pushed to `main`.
2. A pull request merges only when the build, tests, linters, secret scan and dependency scan pass.
3. A pull request does one thing. Aim for under 400 changed lines.
4. A bug fix includes a test that fails without the fix.
5. **Before every commit**, have another agent using a different model from another provider
   [review the staged change](practice/changes.md#review). High risk needs a second reviewer from
   a third provider. Follow-up reviews scope to the new diff after full coverage, only material
   defects block, and each review cycle allows three rounds. Push only cleared work.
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

1. An agent [keeps going](practice/agents.md#keep-going) from local checks and review through the
   pull request and any fixes CI needs.
2. If a choice can be undone, it decides and says so. If not, it asks James once, with a recommendation, and
   works on something else meanwhile.
3. It merges when the [rules](practice/changes.md#risk) are met. It never goes around a check, gives itself
   more access, or deletes data that can't be made again.
4. It uses its own identity and keys, never a person's, on machines [set up for it](practice/access.md).
5. It runs its commands in bash, never zsh.
6. It reports what it ran, what failed and what it did not check.

## Written down

1. Every repository, and every sub-project in it, has a [`README.md`](practice/writing.md#readme) with the
   same parts in the same order.
2. Every repository has a [`CHANGELOG.md`](practice/writing.md#changelog) and an `AGENTS.md` of 40 lines at
   most.
3. For a desktop app targeting several operating systems, follow [Cross-platform apps](practice/cross-platform-apps.md)
   from the first platform. Record the targets and tasks in the [platform guide](templates/platforms.md).
4. A decision that would be costly to undo gets a one-page record in `docs/adr/`.

## Doing it differently

A repository may differ from any rule except the one on secrets. Add one line under `Differences` in
its `AGENTS.md` with the rule and the reason. Merging the pull request is the approval. When the
reason stops being true, delete the line.
