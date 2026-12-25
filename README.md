# KofTwentyTwo standards

How everything at KofTwentyTwo is written, tested, shipped and run. One person owns all of it, and
most of the typing is done by AI agents, so the pages are short enough to be read every time.

## What to read

1. [CORE.md](CORE.md), always. It is one page and applies to every repository.
2. [code/README.md](code/README.md) before writing any code, then the page for the language.
3. The practice page for the kind of work, only when the work is of that kind.

| Code | Practice |
| --- | --- |
| [Java](code/java.md) | [Changes](practice/changes.md): branches, pull requests, review, CI, dependencies |
| [Kotlin and Android](code/kotlin.md) | [Testing](practice/testing.md) |
| [Swift, iOS and macOS](code/swift.md) | [Agents](practice/agents.md): access, hosts, what they may do |
| [C# and Windows](code/csharp.md) | [Security](practice/security.md): accounts, secrets, data, incidents |
| [TypeScript, React and CSS](code/typescript.md) | [Infrastructure](practice/infrastructure.md): OpenTofu, Ansible, Kubernetes, containers, Nix |
| [Python](code/python.md) | [Services](practice/services.md): APIs, jobs, messages, logs, health |
| [Go](code/go.md) | [Apps](practice/apps.md): web, mobile, desktop, accessibility, privacy |
| [Rust](code/rust.md) | [Releases](practice/releases.md): versions, signing, support, vulnerabilities |
| [C, C++ and shaders](code/cpp.md) | [Hardware](practice/hardware.md): electrical, boards, enclosures, firmware |
| [Bash and PowerShell](code/shell.md) | [Writing](practice/writing.md): READMEs, decisions, guides, websites |
| [SQL and migrations](code/sql.md) | |

[`configs/`](configs) holds the formatter, linter and scanner settings. [`templates/`](templates)
holds starting files for a new repository. [`tools/check.py`](tools/check.py) checks a repository
against the parts of the core that a script can judge.

## How to read a rule

A plain statement is a rule. "Prefer" means use judgment. When a setting in `configs/` and a page
disagree, the setting wins and the page is wrong.

## Start a repository

1. Copy [`templates/repo/`](templates/repo) and fill in the blanks.
2. Copy the settings named on the language page, plus these for every repository:
   [`.editorconfig`](configs/editorconfig/.editorconfig),
   [`.pre-commit-config.yaml`](configs/pre-commit/.pre-commit-config.yaml) and
   [`.gitleaks.toml`](configs/security/.gitleaks.toml). Add
   [`trivy.yaml`](configs/security/trivy.yaml) and [`zizmor.yml`](configs/security/zizmor.yml) when there
   are dependencies or workflows.
3. Protect `main`: pull requests only, passing checks required, squash merge, delete the branch.
4. Run `python tools/check.py <path>` from a clone of this repository.

## Set up an editor

- **IntelliJ and its relatives:** copy [`.idea`](configs/intellij/project/.idea) into the repository. It
  brings the code style, Checkstyle and the KofTwentyTwo license header. Kingsrook projects use
  [their own header](configs/intellij/Kingsrook_Copyright_Profile.xml).
- **VS Code:** copy [`settings.json`](configs/vscode/settings.json) into `.vscode`.
- **Eclipse:** import [the formatter profile](configs/eclipse/eclipse-formatter.xml).

## Change a standard

Open a pull request. A new rule replaces an old one, or says why the total should grow. Prefer
changing a setting to writing a sentence. A page stays under about 700 words; only the house style may
run longer.

A rule that breaks existing repositories is a new major version. Version 1, with numbered rules and
an exceptions register, is in the history up to the tag `v1.2.1` and shortly after it.

## Licenses

Pages are [CC BY 4.0](LICENSE-docs). Settings, templates and scripts are [MIT](LICENSE). The code
style began as the Kingsrook style from [QQQ](https://github.com/QRun-IO/qqq), and the files adopted
from it stay under Apache-2.0; see [NOTICE](NOTICE).
