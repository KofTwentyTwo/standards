# Companies

How one set of standards serves several companies without mixing them.

## How it fits together

Each company keeps a private standards repository on its own forge:

| In it | What it is |
| --- | --- |
| `shared/` | A copy of one released version of this repository, unchanged, with its license files |
| `COMPANY.md` | What the company does differently, and the rules only it has |
| `company.toml` | The same answers, for the tools |

- The company's people, agents and pipelines read that copy, never this repository. A change here reaches
  nobody else until they take it.
- Taking a new version is a pull request there, reviewed the way that company reviews.
- Nothing about a company is written here, because this repository is public: no names, systems or rules.
- An improvement that would help everybody comes here as new text, with nothing of the company in it.

## What each company answers

`COMPANY.md` answers these, in this order, in one page. A policy the company already has is linked, not
copied.

| Question | KofTwentyTwo's answer |
| --- | --- |
| Which branches, and what are they called? | [One `main`, short branches](changes.md#branches-and-commits) |
| Does a change need a ticket? | No |
| Who approves, and who merges? | [The risk decides](changes.md#risk) |
| May a bot or an agent merge? | Yes, everything that meets the rules |
| Which pipelines? | [`ci-workflows`](pipelines.md) |
| Who deploys, and who applies infrastructure? | The pipeline, after the merge |
| Which AI tools, on whose subscription, on which machines? | Its own, on [its own agent hosts](access.md#machines) |
| Which account do agents use? | Their own, never a person's |
| Who gives access, and for how long? | [James, for 30 days](access.md#access-lasts-30-days) |
| Which data may no agent or test see? | [Personal data and secrets](security.md) |
| Who is asked when something waits? | [James](agents.md#asking-james) |

Where a page here says James, another company reads the people its own page names.

An agent there still [keeps going](agents.md#keep-going). What changes is where it stops: at an open, green
pull request with a reviewer asked, if that company wants a person to merge.

## `company.toml`

| Setting | Meaning |
| --- | --- |
| `forge.kind`, `forge.url` | `gitea` or `github`, and its address |
| `forge.protected` | Branches nobody pushes to. Pull requests are compared with the first |
| `forge.approvals` | How many people approve a pull request, at least |
| `repository.files` | Files each repository needs beyond the [usual ones](repositories.md#files) |
| `repository.readme` | The parts of a README, in order |
| `pipeline.folders` | Where pipelines are kept |
| `pipeline.required` | `false` when the forge runs them for every repository by itself |
| `pipeline.retired` | Folders of a system no longer used |
| `comments.never` | Patterns that don't belong in a comment, such as ticket numbers |
| `settings.repository`, `settings.branch` | Forge settings that differ from [`audit.py`](../tools/audit.py) |

```bash
python shared/tools/check.py ../orders --company company.toml
python shared/tools/audit.py example-company --company company.toml
```

## Agents and machines

- **An agent host belongs to one company.** Its accounts, keys, tools, model subscription and copy of the
  standards are that company's. Keep each company's agent host separate from the shared Mac.
- A company's page is written and changed on its own host, because a conversation is a copy of what was read
  in it.
- One screen can show the agent hosts of every company. The person crosses over; the hosts never do.
- Each runner serves one company. For iOS and macOS, runners share the
  [designated Mac](access.md#machines) while keeping accounts, files and credentials separate.

## Add a company

1. Ask whoever is responsible for its policies. If it already has standards, they stay, and `COMPANY.md`
   points at them.
2. In its standards repository, copy a version tag of this one into `shared/`.
3. Copy [`COMPANY.md` and `company.toml`](../templates/company), and answer every question.
4. Run `check.py` on three real repositories. Fix the answers until every finding is one you agree with.
5. Add the check to that company's shared pipeline, reporting only. Make it required once `main` is clean.
6. Set up its first agent host.
