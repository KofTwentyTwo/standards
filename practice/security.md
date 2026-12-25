# Security

## Accounts and secrets

- Every account uses a passkey or a hardware key where the service allows it, never a text message.
- Recovery codes are kept offline, away from the password manager.
- A trusted person can take over: a named successor, and written instructions kept privately.
- Machines, SSH keys and secrets follow the [access page](access.md).
- Never print a secret to check that it works. Check that the thing it opens works.
- If one leaks: revoke it, replace it, look at what it was used for, then fix how it leaked. Removing it
  from Git doesn't undo a leak.

## Threat model

A project with logins, money, personal data or a listening port keeps a short
[threat model](../templates/threat-model.md). Update it when a change adds one of those, a new parser,
or a new way in.

## In the code

- Check permission on the server for every request, for the exact record asked for.
- Use the platform's cryptography and sign-in. Never write your own.
- Refuse by default: an unknown user, type or state gets nothing.
- Treat every file, message and address from outside as hostile until it is checked.
- Errors shown to a person don't reveal internals. Logs hold the detail, without secrets or personal data.

## Personal data

Collect only what a feature needs, say what is kept and for how long, and be able to delete it. Usage
reporting is off until the person turns it on. A feature that sends data to an AI service says which one
and what it sends, and can be turned off.

## Fixing vulnerabilities

| Severity | Fixed within |
| --- | --- |
| Critical | 7 days |
| High | 30 days |
| Medium | 90 days |
| Low | The next release |

A finding that doesn't apply is suppressed in the scanner's own file, with the reason and an end date.

## When something goes wrong

1. **Contain it.** Revoke access, stop the workflow, take the release down.
2. **Work out what happened.** What was reached, when, and who is affected.
3. **Rebuild from a known good commit.** Replace every secret the attacker could have seen.
4. **Tell the people affected,** within 72 hours when their security is at risk.
5. **Change one thing** so it can't happen the same way again.

Keep private notes as you go.
