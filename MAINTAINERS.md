# Maintainers and repositories

Who has access to KofTwentyTwo's sensitive resources (repository administration,
release publishing, package namespaces, signing identities), and which repositories
make up KofTwentyTwo software. Changes to this file go through a pull request
([GOVERNANCE.md](GOVERNANCE.md)).

## People

| Name | GitHub | Role | Access | Since |
| --- | --- | --- | --- | --- |
| James Maes | [@KofTwentyTwo](https://github.com/KofTwentyTwo) | Maintainer, security contact | Admin on all repositories; owner of package namespaces and signing identities | 2026 |

Security reports go through each repository's private vulnerability reporting
([SECURITY.md](SECURITY.md)), not to personal channels.

## Repositories

The Product-tier repositories: public, publishing releases, and held to every standard
([`K22-REPO-42`](standards/repository.md#repository-hygiene)). Each will state its
conformance version in its README once it passes the conformance checker.

| Repository | What it is | Tier | Conformance |
| --- | --- | --- | --- |
| [standards](https://github.com/KofTwentyTwo/standards) | These policies, standards, configs, and reusable workflows | Product | Not yet: rulesets and CI being added |
| [AppKit](https://github.com/KofTwentyTwo/AppKit) | Shared foundation packages for Windows desktop apps | Product | Adoption in progress |
| [MarkdownViewr.Windows](https://github.com/KofTwentyTwo/MarkdownViewr.Windows) | Windows Markdown reader based on Darin Kelkhoff's macOS markdownViewr and AppKit | Product | Adoption in progress: release acceptance, signing and maintainer review pending |
| [windows-app-template](https://github.com/KofTwentyTwo/windows-app-template) | Reusable AppKit Windows app starter with optional CLI and stable/dev release workflows | Product | Adoption in progress: shared defaults and release controls in review |
| [gclo](https://github.com/KofTwentyTwo/gclo) | Clone and update every repository of a GitHub organization (Windows app and CLI) | Product | Adoption in progress: standards gates, governance files, and the Kingsrook layout are in review (gclo #62); settings and exceptions pending |
| [qqq-ios](https://git.kof22.com/QRun-IO/qqq-ios) | Universal native iOS and iPadOS client for the QQQ Semantic UI API v1 | Product | Adoption in progress: daily-driver convergence, security/governance baseline, and Gitea/tooling exceptions EX-0016 and EX-0017 |
| [qqq-cli](https://git.kof22.com/QRun-IO/qqq-cli) | QQQ command-line client, terminal UI and TypeScript libraries | Product | Adoption in progress with OpenSSF enrollment and hosted checks pending |

### QRun-IO QQQ 4.3 candidates

These public Gitea repositories target the Product tier for the QQQ 4.3 release.
The links and archive status were checked on 2026-12-17. Maintainer approval,
OpenSSF enrollment and release certification remain open. This inventory does
not grant access or authorize publication. Starter templates are reviewed as
source examples and have no implied package release.

| Repository | Role | Tier | Conformance |
| --- | --- | --- | --- |
| [qbit-alerts](https://git.kof22.com/QRun-IO/qbit-alerts) | QBit | Product | Review pending |
| [qbit-assistant](https://git.kof22.com/QRun-IO/qbit-assistant) | QBit | Product | Review pending |
| [qbit-authentik](https://git.kof22.com/QRun-IO/qbit-authentik) | QBit | Product | Review pending |
| [qbit-backups](https://git.kof22.com/QRun-IO/qbit-backups) | QBit | Product | Review pending |
| [qbit-bom](https://git.kof22.com/QRun-IO/qbit-bom) | Shared Maven parent and build checks | Product | Review pending |
| [qbit-cdn](https://git.kof22.com/QRun-IO/qbit-cdn) | QBit | Product | Review pending |
| [qbit-cluster](https://git.kof22.com/QRun-IO/qbit-cluster) | QBit | Product | Review pending |
| [qbit-cms](https://git.kof22.com/QRun-IO/qbit-cms) | QBit | Product | Review pending |
| [qbit-collaboration](https://git.kof22.com/QRun-IO/qbit-collaboration) | QBit | Product | Review pending |
| [qbit-crm](https://git.kof22.com/QRun-IO/qbit-crm) | QBit | Product | Review pending |
| [qbit-custom-apps](https://git.kof22.com/QRun-IO/qbit-custom-apps) | QBit | Product | Review pending |
| [qbit-customizable-table-views](https://git.kof22.com/QRun-IO/qbit-customizable-table-views) | QBit | Product | Review pending |
| [qbit-data-analysis](https://git.kof22.com/QRun-IO/qbit-data-analysis) | QBit | Product | Review pending |
| [qbit-db-performance](https://git.kof22.com/QRun-IO/qbit-db-performance) | QBit | Product | Review pending |
| [qbit-document-generation](https://git.kof22.com/QRun-IO/qbit-document-generation) | QBit | Product | Review pending |
| [qbit-edi](https://git.kof22.com/QRun-IO/qbit-edi) | QBit | Product | Review pending |
| [qbit-email](https://git.kof22.com/QRun-IO/qbit-email) | QBit | Product | Review pending |
| [qbit-file-gateway](https://git.kof22.com/QRun-IO/qbit-file-gateway) | QBit | Product | Review pending |
| [qbit-geo-data](https://git.kof22.com/QRun-IO/qbit-geo-data) | QBit | Product | Review pending |
| [qbit-help](https://git.kof22.com/QRun-IO/qbit-help) | QBit | Product | Review pending |
| [qbit-jobs](https://git.kof22.com/QRun-IO/qbit-jobs) | QBit | Product | Review pending |
| [qbit-marketing](https://git.kof22.com/QRun-IO/qbit-marketing) | QBit | Product | Review pending |
| [qbit-middleware-mcp](https://git.kof22.com/QRun-IO/qbit-middleware-mcp) | QBit | Product | Review pending |
| [qbit-mobile-scanners](https://git.kof22.com/QRun-IO/qbit-mobile-scanners) | QBit | Product | Review pending |
| [qbit-object-storage](https://git.kof22.com/QRun-IO/qbit-object-storage) | QBit | Product | Review pending |
| [qbit-printing](https://git.kof22.com/QRun-IO/qbit-printing) | QBit | Product | Review pending |
| [qbit-qa-capture](https://git.kof22.com/QRun-IO/qbit-qa-capture) | QBit | Product | Review pending |
| [qbit-quick-search](https://git.kof22.com/QRun-IO/qbit-quick-search) | QBit | Product | Review pending |
| [qbit-record-files](https://git.kof22.com/QRun-IO/qbit-record-files) | QBit | Product | Review pending |
| [qbit-redis](https://git.kof22.com/QRun-IO/qbit-redis) | QBit | Product | Review pending |
| [qbit-release-notes](https://git.kof22.com/QRun-IO/qbit-release-notes) | QBit | Product | Review pending |
| [qbit-scripting](https://git.kof22.com/QRun-IO/qbit-scripting) | QBit | Product | Review pending |
| [qbit-secured-data](https://git.kof22.com/QRun-IO/qbit-secured-data) | QBit | Product | Review pending |
| [qbit-session-store](https://git.kof22.com/QRun-IO/qbit-session-store) | QBit | Product | Review pending |
| [qbit-sftp-data-integration](https://git.kof22.com/QRun-IO/qbit-sftp-data-integration) | QBit | Product | Review pending |
| [qbit-slack](https://git.kof22.com/QRun-IO/qbit-slack) | QBit | Product | Review pending |
| [qbit-sql-workbench](https://git.kof22.com/QRun-IO/qbit-sql-workbench) | QBit | Product | Review pending |
| [qbit-standard-process-trace](https://git.kof22.com/QRun-IO/qbit-standard-process-trace) | QBit | Product | Review pending |
| [qbit-template-application](https://git.kof22.com/QRun-IO/qbit-template-application) | Starter template | Product | Review pending |
| [qbit-template-data](https://git.kof22.com/QRun-IO/qbit-template-data) | Starter template | Product | Review pending |
| [qbit-template-extension](https://git.kof22.com/QRun-IO/qbit-template-extension) | Starter template | Product | Review pending |
| [qbit-tools](https://git.kof22.com/QRun-IO/qbit-tools) | QBit | Product | Review pending |
| [qbit-user-role-permissions](https://git.kof22.com/QRun-IO/qbit-user-role-permissions) | QBit | Product | Review pending |
| [qbit-web-performance](https://git.kof22.com/QRun-IO/qbit-web-performance) | QBit | Product | Review pending |
| [qbit-webhooks](https://git.kof22.com/QRun-IO/qbit-webhooks) | QBit | Product | Review pending |
| [qbit-wms](https://git.kof22.com/QRun-IO/qbit-wms) | QBit | Product | Review pending |
| [qbit-workflows](https://git.kof22.com/QRun-IO/qbit-workflows) | QBit | Product | Review pending |
| [qbit-worm-audit](https://git.kof22.com/QRun-IO/qbit-worm-audit) | QBit | Product | Review pending |

### Awaiting classification

These public repositories publish releases and will be classified as Product (and
brought into conformance) or moved to Internal in a later pull request:
CommandTabFree, intellij-commentator-plugin, Jarvis, license-tool, limen,
Lukes-Rocket-Launcher, Munitor, notion-sql, obsidian-penny.

Every other repository is Internal tier until it is listed above
([scope](policies/README.md#scope)).
