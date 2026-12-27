# KofTwentyTwo standards

Level: Everything

Public pages, settings and templates that every repository James builds follows, at any company. `README.md` is the map.

Use `KofTwentyTwo/standards` on `main` at `~/.local/share/standards`. For a fresh copy, run `git clone --depth 1 --branch main "$(git remote get-url origin)" ../kof-standards` in bash.
Read `CORE.md`, `practice/agents.md`, `code/README.md` and `practice/changes.md`. For the files you change, see `code/kotlin.md`, `code/python.md`, `code/shell.md`, `code/typescript.md`.

## Commands

```bash
npx markdownlint-cli2 "**/*.md"
lychee --offline --include-fragments "./**/*.md"
python -m unittest discover tools
python tools/check.py . --all
```

## Map

`CORE.md` sets the common rules. `code/` and `practice/` explain them. `configs/`, `templates/` and `tools/` implement them.

## Traps

- Keep it small. A new rule replaces an old one; a page stays under about 700 words, examples aside.
- Write for someone who has never seen the repository. No rule numbers, no history, no process.
- The example on a language page is the exemplar agents copy. Run that language's formatter and linter
  on it after any edit.
- Other repositories load `configs/` files by path from `main`. Don't move or rename them.
- `default.json` is the Renovate preset every repository extends.
- This repository is public. No host names, addresses or customers, and nothing about another company.

## Differences

Release workers normally run on version tags. The isolated standards publisher runs on approved
pushes to protected `main` because it must create the version tag and update `v2` together.
Ordinary runners have no publishing access.
