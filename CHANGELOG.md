# Changelog

## Unreleased

### Added for the next release

- Approved 2.x releases have a shared workflow for signed tags and Gitea release notes.

### Changed for the next release

- All iOS and macOS builds and publishing use one shared Mac. Release credentials stay isolated.
- Size alone no longer escalates a low- or medium-risk change to high risk. Follow-up and
  automated forge reviews scope to the incremental diff after completed full coverage, block only
  on material defects while logging polish as follow-ups, and apply the three-round limit per
  review cycle.

## 2.1.0 - 2026-12-27

### Added

- Cross-platform desktop apps have a common layout, terminal conventions and a platform guide template.
  Put `App: cross-platform` in `AGENTS.md` when starting an app, even before its first port.
- The repository checker looks for the reading instruction, guide and README link on declared apps.
  It also flags missing declarations when adding a platform in the standard layout. Existing apps
  without a guide can adopt it with their next port.
- The release guide covers Linux package verification. The pipeline guide explains how to combine
  platform jobs and what to do while the Linux desktop workflow is unavailable.

### Changed

- KOF pipelines use the company mirror for Maven Central downloads.
- Another agent using a different model from another provider reviews the staged change before
  every commit. Only cleared work can be pushed. The three-round limit includes follow-up commits.
- The access guide spells out how to name accounts and keys.

## 2.0.0 - 2026-12-25

### Added in 2.0.0

- Standards for setting up and auditing repositories, for pipelines by kind of repository, and for READMEs
  and changelogs.
- A pipeline to copy for each of 15 kinds of repository. The common checks run everywhere without copying.
- Pages for infrastructure, services, apps, agents, shaders, Nix, Ansible, Kubernetes and containers.
- `tools/check.py`, which checks one repository, and `tools/audit.py`, which checks every one.
- `access.md`, for machines, SSH keys and secrets.
- `companies.md`, `company.toml` and a template, so that other companies can use these standards with their own
  forge, approvals and pipelines.

### Changed in 2.0.0

- Everything is rewritten as short plain pages. Rules have no numbers.
- Every comment sits in a box. `///` and docstrings are gone, and the linters no longer ask for them.
- Coverage is 90% of changed lines and never falling, instead of 100% for libraries.
- Agents and scripts use bash, never zsh.
- Agents work without waiting. Pull requests merge when the checks and reviews pass; James doesn't merge them.

### Removed in 2.0.0

- The policies, the exceptions register, the framework maps, the conformance checker, the workstation
  setup and the reusable GitHub workflows. Version 1 is in the history, up to the tag `v1.2.1`.
