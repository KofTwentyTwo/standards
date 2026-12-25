# KofTwentyTwo standards

Level: Everything

Public pages, settings and templates that every KofTwentyTwo repository follows. `README.md` is the map.

## Check

```bash
npx markdownlint-cli2 "**/*.md"
lychee --offline --include-fragments "./**/*.md"
python tools/test_check.py && python tools/test_audit.py
python tools/check.py . --all
```

## Working here

- Keep it small. A new rule replaces an old one; a page stays under about 700 words, examples aside.
- Write for someone who has never seen the repository. No rule numbers, no history, no process.
- The example on a language page is the exemplar agents copy. Run that language's formatter and linter
  on it after any edit.
- Other repositories load `configs/` files by path from `main`. Don't move or rename them.
- `default.json` is the Renovate preset every repository extends.
- This repository is public. No host names, addresses, customer names or employer documents.

## Differences

- `pipeline`: runs the checker from its own branch, because the shared job runs the released one.
