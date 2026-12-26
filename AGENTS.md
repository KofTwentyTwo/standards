# standards

Level: Everything

Read [AGENTS.workflow.md](AGENTS.workflow.md) and [AGENTS.project.md](AGENTS.project.md) before starting. The project rules there apply to every agent.

Use `KofTwentyTwo/standards` on `main` at `~/.local/share/standards`. For a fresh copy, run `git clone --depth 1 --branch main "$(git remote get-url origin)" ../kof-standards` in bash.
Read `CORE.md`, `practice/agents.md`, `code/README.md` and `practice/changes.md`. For the files you change, see `code/kotlin.md`, `code/python.md`, `code/shell.md`, `code/typescript.md`.

## Commands

```bash
pwsh tools/Test-RepoConformance.ps1 -SelfTest
```

## Map

`configs/` and `templates/` supply consumer files. `tools/Test-RepoConformance.ps1` checks this version of the rules.

## Traps

Keep published rule identifiers stable. Read the current standards in a separate checkout before changing this older layout.

## Differences

None.
