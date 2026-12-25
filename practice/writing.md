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
| `README.md` | What is this, how do I use it, how do I get help |
| `AGENTS.md` | How do I build, check and find my way around, in 40 lines |
| `docs/adr/` | Why is it like this |
| `docs/` | How do I do a particular job, one page per job |
| `SECURITY.md` | How do I report a problem privately, when others install it |

Write a fact in one place and link to it. Documentation changes in the same pull request as the code. A
page nobody would miss gets deleted. Plans, status reports and session notes belong in issues, not in
the repository.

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
