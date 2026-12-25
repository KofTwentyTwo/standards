# KofTwentyTwo standards

Level: Everything

Public pages, settings and templates that every repository James builds follows, at any company. `README.md` is the map.

## Check

```bash
npx markdownlint-cli2 "**/*.md"
lychee --offline --include-fragments "./**/*.md"
python -m unittest discover tools
python tools/check.py . --all
```

## Working here

- Keep it small. A new rule replaces an old one; a page stays under about 700 words, examples aside.
- Write for someone who has never seen the repository. No rule numbers, no history, no process.
- The example on a language page is the exemplar agents copy. Run that language's formatter and linter
  on it after any edit.
- Other repositories load `configs/` files by path from `main`. Don't move or rename them.
- `default.json` is the Renovate preset every repository extends.
- This repository is public. No host names, addresses or customers, and nothing about another company.
