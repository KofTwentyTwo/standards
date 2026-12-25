# Writing

For READMEs, guides, decisions, release notes, websites and messages.

## Voice

- Say the main point first. Short sentences, everyday words.
- Say what to do, not what not to do. Give the command, then the reason if it isn't obvious.
- One word per idea, used the same way each time.
- Spell out an abbreviation the first time. Assume the reader is smart and new.
- No emoji, no exclamation marks, no "simply" or "just", no praise for our own work.
- A date, number or claim is one somebody checked.

## What a repository has

| File | What it answers |
| --- | --- |
| `README.md` | What is this, how do I use it, how do I work on it, how do I get help |
| `CHANGELOG.md` | What changed for the people who use it |
| `AGENTS.md` | How do I build, check and find my way around, in 40 lines |
| `docs/adr/` | Why is it like this |
| `docs/` | How do I do a particular job, one page per job |
| `SECURITY.md` | How do I report a problem privately, when others install it |

Write a fact in one place and link to it. Documentation changes in the same pull request as the code. A
page nobody would miss gets deleted. Plans, status reports and session notes belong in issues, not in
the repository.

## README

Every repository has one, and so does every **sub-project**: any folder that is built, published or
deployed by itself. In practice that is a folder with its own `package.json`, `pom.xml`, `.csproj`,
`Cargo.toml`, `go.mod`, `pyproject.toml`, `Package.swift`, Gradle file, Helm chart or KiCad project.

A repository's README has these parts, in this order. The [template](../templates/repo/README.md) has all
of them.

| Part | What it answers | Needed |
| --- | --- | --- |
| Title, first lines, status | What is it, who is it for, can I rely on it | Always |
| Picture | What does it look like | It has a screen |
| `Quick start` | How do I get something real working in five minutes | Always |
| `Settings` | What can I change, and what are the defaults | It has any |
| `Develop` | What do I install, and how do I build, test and run it | Always |
| `Layout` | What is in each folder, with a link to each sub-project | Always |
| `Release` | How does it reach people, and how do I go back | It ships or deploys |
| `Help` | Who owns it, and where are the guides | Always |

A sub-project's README is shorter: what it is, how the rest of the repository uses it, how to build and
test it alone, and a link back up.

- Every command works when pasted. Every link opens.
- Keep it to what a newcomer needs. Longer explanations are pages in `docs/`.
- No history, plans, badges for show or "coming soon".

**Read it before every merge.** Read the README of each project the change touches from top to bottom, and
fix what is no longer true in the same pull request. The reviewer does the same and reports any sentence
the change made wrong. A pull request that adds or removes a sub-project always changes `Layout`.

## CHANGELOG

Every repository has a `CHANGELOG.md`, written for the people who use the thing.

- Any change they would notice gets a line under `Unreleased`, in the same pull request: every `feat`,
  `fix` and `perf`, every security fix and everything that breaks. Refactoring, tests and pipelines don't.
- Group lines under `Added`, `Changed`, `Fixed`, `Removed` and `Security`. Start with what breaks, and say
  what to do about it.
- Say what is different for them, not what was done: "Labels print on the first try after a reconnect",
  not "Refactor printer retry logic".
- A release renames `Unreleased` to `## 1.4.0 - 2026-12-25`. The release notes are that section, copied by
  the pipeline. A service that deploys on every merge uses the date alone.
- Sub-projects that release together share the one at the top. One that has its own version has its own.

## Decisions

Write an [ADR](../templates/adr.md) when undoing the choice later would hurt: a framework, a data
format, a public API, a vendor. One page: the situation, the choice, what was turned down and what it
costs. Never edit an old decision. Write a new one that replaces it.

## Guides

- Start from a clean machine and follow every step before publishing it.
- Every step says how to tell that it worked.
- Example code runs. Test it in CI where that is practical.

## Websites and articles

- One page, one purpose, with its main action visible without scrolling.
- Headings make sense when read alone. Links say where they go.
- Every image that carries meaning has alternative text.
- Quote people exactly and with permission. Name the source of a number.
- Use only words, pictures and fonts we have the right to use.
- Someone other than the author reads it before it is public. A different model counts for small changes.
