# KofTwentyTwo standards

How everything James Maes builds is written, tested, shipped and run. Most of the typing is done by AI
agents, so the pages are short enough to be read every time. KofTwentyTwo follows them as they are; other
companies [add a page of their own](practice/companies.md).

**Status:** in use. Version 2 is a complete rewrite.

## Quick start

### Read

1. [CORE.md](CORE.md), always. It is one page and applies to every repository.
2. [code/README.md](code/README.md) before writing any code, then the page for the language.
3. The practice page for the kind of work, only when the work is of that kind.

| Code | Practice |
| --- | --- |
| [Java](code/java.md) | [Changes](practice/changes.md): branches, pull requests, review, CI, dependencies |
| [Kotlin and Android](code/kotlin.md) | [Testing](practice/testing.md) |
| [Swift, iOS and macOS](code/swift.md) | [Agents](practice/agents.md): working alone, what still waits |
| [C# and Windows](code/csharp.md) | [Security](practice/security.md): accounts, data, vulnerabilities, incidents |
| [TypeScript, React and CSS](code/typescript.md) | [Infrastructure](practice/infrastructure.md): OpenTofu, Ansible, Kubernetes, containers, Nix |
| [Python](code/python.md) | [Services](practice/services.md): APIs, jobs, messages, logs, health |
| [Go](code/go.md) | [Apps](practice/apps.md): web, mobile, desktop, accessibility, privacy |
| [Rust](code/rust.md) | [Releases](practice/releases.md): versions, signing, support, vulnerabilities |
| [C, C++ and shaders](code/cpp.md) | [Hardware](practice/hardware.md): electrical, boards, enclosures, firmware |
| [Bash and PowerShell](code/shell.md) | [Writing](practice/writing.md): READMEs, decisions, guides, websites |
| [SQL and migrations](code/sql.md) | [Repositories](practice/repositories.md): files, settings, audits |
| | [Cross-platform apps](practice/cross-platform-apps.md) and [platform guide template](templates/platforms.md) |
| | [Pipelines](practice/pipelines.md): which shared workflow each kind uses |
| | [Access](practice/access.md): machines, SSH and secrets |
| | [Companies](practice/companies.md): what is shared, what each company decides |

### How to read a rule

A plain statement is a rule. "Prefer" means use judgment. When a setting in `configs/` and a page
disagree, the setting wins and the page is wrong.

### Start a repository

1. Copy [`templates/repo/`](templates/repo) and fill in the blanks.
2. For a [cross-platform desktop app](practice/cross-platform-apps.md), put `App: cross-platform` on
   its own line in `AGENTS.md`. Fill in [the guide](templates/platforms.md) as `docs/platforms.md`
   and link it from the README, even when only the first platform exists.
3. Copy the [pipeline for its kind](practice/pipelines.md#pick-your-kind) into `.gitea/workflows/`.
4. Copy the settings named on the language page, plus the ones
   [every repository has](practice/repositories.md#files).
5. [Create the repository and verify its settings](practice/repositories.md#settings).
6. Run `python tools/check.py <path>` from a clone of this repository.

### Set up an editor

- **IntelliJ and its relatives:** copy [`.idea`](configs/intellij/project/.idea) into the repository. It
  brings the code style, Checkstyle and the KofTwentyTwo license header. Kingsrook projects use
  [their own header](configs/intellij/Kingsrook_Copyright_Profile.xml).
- **VS Code:** copy [`settings.json`](configs/vscode/settings.json) into `.vscode`.
- **Eclipse:** import [the formatter profile](configs/eclipse/eclipse-formatter.xml).

## Develop

You need Python 3.12, Node and [lychee](https://github.com/lycheeverse/lychee).

```bash
npx markdownlint-cli2 "**/*.md"
lychee --offline --include-fragments "./**/*.md"
python -m unittest discover tools
python tools/check.py . --all
```

Change a standard by pull request. A new rule replaces an old one, or says why the total should grow.
Prefer changing a setting to writing a sentence. A page stays under about 700 words, not counting examples.

## Layout

| Folder | What it is |
| --- | --- |
| [`CORE.md`](CORE.md) | The page everybody reads |
| [`code/`](code/README.md) | The house style, and a page for each language |
| [`practice/`](practice) | A page for each kind of work |
| [`configs/`](configs) | Settings for formatters, linters, editors and scanners |
| [`templates/`](templates) | Starting files for repositories, pipelines, platform guides, companies, decisions and reviews |
| [`tools/`](tools) | `check.py` checks one repository; `audit.py` checks every repository on a forge |
| `company.toml` | KofTwentyTwo's own answers, for the tools |
| `default.json` | The Renovate settings every repository shares |

## Release

For an approved 2.x release, put the version and full SHA of the tested `main` commit in
[`release.txt`](release.txt). The owner sets `STANDARDS_RELEASE` to the same line before merge.
The [release workflow](.gitea/workflows/release.yaml) checks the request on the branch. On a matching
push to `main`, the isolated publisher verifies both commits and their checks, pushes the signed
version and `v2` together, then publishes the changelog notes. A skipped publisher means no release.
If approval comes later, rerun the current `main` push after setting the variable. Clear it after
publication. To stop releases, disable worker access and keep published tags intact.

Use `v2` for compatible updates or pin a version. Breaking rules require a new major version.

## Help

James Maes owns this. Open an issue, or see [what changed](CHANGELOG.md). Version 1, with numbered rules, is
in the history up to the tag `v1.2.1` and shortly after it.

### Licenses

Pages are [CC BY 4.0](LICENSE-docs). Settings, templates and scripts are [MIT](LICENSE). The code
style began as the Kingsrook style from [QQQ](https://github.com/QRun-IO/qqq), and the files adopted
from it stay under Apache-2.0; see [NOTICE](NOTICE).
