# Testing

Tests exist so a change can merge without fear. A test that can't fail, or that only repeats the code,
makes that worse.

## What to test

- Test behavior through the same door callers use. A refactor should not break a test.
- A bug fix starts with a test that fails for the reported reason.
- Cover the ordinary case, the edges, and what happens when the input is wrong or the other side is down.
- Use the real database, file system or parser when it can run locally or in a container. Fake only
  what can't.
- Drive the few journeys that matter most, such as signing in or placing an order, through the real app.

Every test runs with one command, listed in `AGENTS.md`.

## How much

One hundred percent is not the goal. It rewards tests for getters and leaves the hard parts no better
checked.

| Code | Bar |
| --- | --- |
| Lines a pull request changes | 90% covered |
| The whole repository | Never drops. Aim for 75% or more |
| Permissions, money, migrations, parsers | Every branch covered, plus mutation testing |

Repositories at the **Runs for people** level or above enforce the first two in CI.

Don't count getters, setters, wiring or generated code. Exclude code that no test can reach by marking
it, with the reason. Never exclude code because it is inconvenient.

Mutation testing changes the code on purpose and checks that a test notices. Use PIT for Java,
Stryker for .NET and TypeScript, and `cargo-mutants` for Rust. Read its report as part of the review.
It is not a gate.

## Keeping tests honest

- The same result every time, in any order. No real clock, time zone, network or shared state.
- Test data is made up. Never a copy of real customers, and never a real secret.
- Tests write to a temporary folder, never to a person's own settings.
- An agent never weakens, skips or deletes a failing test to get a green build. If the test is wrong,
  the pull request says why.

## Parsers

Code that reads files, messages or addresses from outside gets tests with broken input. A complex
parser also gets a fuzz test: a short run on each pull request and a longer one weekly. Every input that
broke it becomes a normal test.
