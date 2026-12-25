# Changelog

## Unreleased

### Added

- Standards for setting up and auditing repositories, for pipelines by kind of repository, and for READMEs
  and changelogs.
- A pipeline to copy for each of 15 kinds of repository. The common checks run everywhere without copying.
- Pages for infrastructure, services, apps, agents, shaders, Nix, Ansible, Kubernetes and containers.
- `tools/check.py`, which checks one repository, and `tools/audit.py`, which checks every one.
- `access.md`, for machines, account names, SSH keys and secrets.
- `companies.md`, `company.toml` and a template, so that other companies can use these standards with their own
  forge, approvals and pipelines.

### Changed

- Everything is rewritten as short plain pages. Rules have no numbers.
- Every comment sits in a box. `///` and docstrings are gone, and the linters no longer ask for them.
- Coverage is 90% of changed lines and never falling, instead of 100% for libraries.
- Agents and scripts use bash, never zsh.
- Agents work without waiting. Pull requests merge when the checks and reviews pass; James doesn't merge them.

### Removed

- The policies, the exceptions register, the framework maps, the conformance checker, the workstation
  setup and the reusable GitHub workflows. Version 1 is in the history, up to the tag `v1.2.1`.
