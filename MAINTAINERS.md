# Maintainers and repositories

Who has access to KofTwentyTwo's sensitive resources (repository administration,
release publishing, package namespaces, signing identities), and which repositories
make up KofTwentyTwo software and hardware. Changes to this file go through a pull request
([GOVERNANCE.md](GOVERNANCE.md)).

## People

| Name | GitHub | Role | Access | Since |
| --- | --- | --- | --- | --- |
| James Maes | [@KofTwentyTwo](https://github.com/KofTwentyTwo) | Maintainer, security contact | Admin on all repositories; owner of package namespaces and signing identities | 2026 |

Security reports go through each repository's private vulnerability reporting
([SECURITY.md](SECURITY.md)), not to personal channels.

## Repositories

The inventory tracks adoption of the applicable standards by repository and tier
([`K22-REPO-42`](standards/repository.md#repository-hygiene)). Each will state its
conformance version in its README once it passes the conformance checker.

| Repository | What it is | Tier | Conformance |
| --- | --- | --- | --- |
| [standards](https://github.com/KofTwentyTwo/standards) | These policies, standards, configs, and reusable workflows | Product | Not yet: rulesets and CI being added |
| [AppKit](https://github.com/KofTwentyTwo/AppKit) | Shared foundation packages for Windows desktop apps | Product | Adoption in progress |
| [Unda22](https://git.kof22.com/KofTwentyTwo/Unda22) | Windows player that generates continuous music and audio-reactive visuals locally | Product | Signed previews available. [Release review](https://git.kof22.com/KofTwentyTwo/Unda22/issues/31) in progress. |
| [PerfectCup](https://git.kof22.com/KofTwentyTwo/PerfectCup) | Cross-platform Ember Bluetooth LE smart mug companion for Windows, macOS, iPhone, and iPad | Product | Adoption in progress: signed Windows and Apple builds on Gitea (`EX-0024`), main and `v*` tag protections enabled; OpenSSF enrollment pending. |
| [Unda22-Hardware](https://git.kof22.com/KofTwentyTwo/Unda22-Hardware) | Open hardware, firmware and software for a modular hi-fi system | Internal | Public engineering preview. Adoption in progress. [Design review](https://git.kof22.com/KofTwentyTwo/Unda22-Hardware/pulls/1) open. No hardware release. |
| [MarkdownViewr.Windows](https://github.com/KofTwentyTwo/MarkdownViewr.Windows) | Windows Markdown reader based on Darin Kelkhoff's macOS markdownViewr and AppKit | Product | Adoption in progress: release acceptance, signing and maintainer review pending |
| [windows-app-template](https://github.com/KofTwentyTwo/windows-app-template) | Reusable AppKit Windows app starter with optional CLI and stable/dev release workflows | Product | Adoption in progress: shared defaults and release controls in review |
| [gclo](https://github.com/KofTwentyTwo/gclo) | Clone and update every repository of a GitHub organization (Windows app and CLI) | Product | Adoption in progress: standards gates, governance files, and the Kingsrook layout are in review (gclo #62); settings and exceptions pending |
| [qbit-assistant](https://git.kof22.com/QRun-IO/qbit-assistant) | In-app Assistant, tool execution and approvals | Product | Adoption in progress. Forge settings and release evidence pending. |
| [qbit-quick-search](https://git.kof22.com/QRun-IO/qbit-quick-search) | Permission-aware discovery and record search | Product | Adoption in progress. Forge settings and release evidence pending. |
| [qbit-scripting-extension](https://git.kof22.com/QRun-IO/qbit-scripting-extension) | Adapter for isolated Scripting contexts, pending upstream integration | Product | Adoption in progress. Forge settings and release evidence pending. |
| [qbit-studio](https://git.kof22.com/QRun-IO/qbit-studio) | Instance-local PostgreSQL apps, processes and reviewed publication | Product | Adoption in progress. Forge settings and release evidence pending. |
| [qqq](https://git.kof22.com/QRun-IO/qqq) | Metadata, actions, backends and UI API for QQQ applications | Product | Adoption in progress. Forge settings and release evidence pending. |
| [qqq-frontend-next](https://git.kof22.com/QRun-IO/qqq-frontend-next) | Next UI web client for the QQQ Semantic UI API v1 | Product | Main and version tags protected. OpenSSF enrollment tracked under EX-0018. Release verification pending. |
| [qqq-ios](https://git.kof22.com/QRun-IO/qqq-ios) | Universal native iOS and iPadOS client for the QQQ Semantic UI API v1 | Product | Adoption in progress: daily-driver convergence, security/governance baseline, and Gitea/tooling exceptions EX-0016 and EX-0017 |
| [qbit-dashboards](https://git.kof22.com/QRun-IO/qbit-dashboards) | Reusable My Dashboards library for QQQ applications | Product | Private repository. Release verification in progress. |
| [qqq-cli](https://git.kof22.com/QRun-IO/qqq-cli) | QQQ command-line client, terminal UI and TypeScript libraries | Product | Adoption in progress with OpenSSF enrollment and hosted checks pending |

### Awaiting classification

These public repositories publish releases and will be classified as Product (and
brought into conformance) or moved to Internal in a later pull request:
CommandTabFree, intellij-commentator-plugin, Jarvis, license-tool, limen,
Lukes-Rocket-Launcher, Munitor, notion-sql, obsidian-penny.

Unlisted repositories default to the Internal tier
([scope](policies/README.md#scope)).
