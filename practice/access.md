# Access

How machines, SSH keys and secrets are set up, so that everything works without asking and nothing is
shared. Real names and addresses stay in the private infrastructure repository.

## Machines

| Kind | Signs in as | Holds | Can reach |
| --- | --- | --- | --- |
| Person's computer | That person | Personal keys, in the password manager | What that person may |
| Agent host | Company agent, no host administrator rights | Its own key and narrow tokens | The forge, package registries, the internet |
| Build runner | The forge | One job's secrets, while it runs | What a build needs |
| Release runner | The forge, for approved version tags or a protected tag creator | Signing and publishing | Registries and stores |
| Server or cluster | Its services; James over the VPN | Its own services' secrets | Named neighbors only |

- A protected operations job can administer approved settings, check deployment health and run
  a reviewed rollback. Bind its short-lived identity to the approved operation and target.
  Keep privileged jobs isolated from pull request code and ordinary runners.
- Every machine is built from code and can be replaced. Nothing is installed by hand and remembered.
- Every machine has automatic updates, a firewall, disk encryption, correct time and monitoring.
- A machine does one job for one company, except for the shared Mac named in the private agent
  configuration. Use that Mac for every iOS and macOS build and release. Keep agent hosts separate.
- On that Mac, isolate workspaces and caches by company and project. Keep personal sessions private.
  Only the protected release job for the right company and tag may use its signing and publishing
  credentials. Ordinary builds and agents never read, export or use them; a release operator
  manages configuration and secret references only, keeping raw private keys in the secret store
  and out of chat logs and ordinary builds. The operator's own SSH key for signing approved tags
  is separate.

## Names

An account's name says who is using it, and it is the same everywhere.

| Account | Whose | Used on |
| --- | --- | --- |
| `james` | A person, by first name | That person's own computers |
| `kof-agent` | A company's coding agents: `<company>-agent` | That company's agent hosts and its forge |

- The two never mix. Agents don't run as a person, and a person doesn't work as an agent.
- Agents work for one company. James can approve forge administration and release-operator access
  for its named agent account under its own identity and SSH key. Forge administration can cover
  [creating and configuring private repositories](repositories.md#settings) for approved projects.
  Separate release-operator access covers the company's private signing repository, runners,
  secret-sync configuration, release approval variables and signing approved release tags.
  Keep the agent account out of organization `Owners`. An existing administrator assigns
  each role and records scope, expiry and revocation. Verify live
  grants before use. Site administration reaches every tenant on a shared forge; stay strictly
  inside the approved company scope. Set release approval variables only to record James's
  decision for that exact scope and link that decision; operator access is never release approval.
- A key is labeled `<account>@<machine>`, such as `kof-agent@build-mac`, on the machine and on the forge.

## SSH

- Keys are Ed25519. One per person per computer, and one per machine. A key never moves; a new machine gets
  a new key.
- Personal keys live in the password manager and ask for approval. **A machine's key is a file on that
  machine,** readable by one account, with no passphrase, because nobody is there to type it. Revoke a
  lost key immediately and audit the account's actions.
- Servers accept keys only, from named accounts, over the VPN. No passwords, no `root`, no agent forwarding.
- Host keys are installed along with the settings. Never turn host checking off to get past a warning.
- The settings say which key goes where, and fail at once instead of asking:

```text
############################################################################
# offer only the key named here, so that a password manager never pops up, #
# and give up quickly, because nobody is there to answer a question.       #
############################################################################
Host *
   IdentitiesOnly yes
   BatchMode yes
   StrictHostKeyChecking yes
   ConnectTimeout 10

Host git.kof22.com
   User git
   IdentityFile ~/.ssh/agent_ed25519
```

## Secrets

- A secret has one home. For machines and services that is the secret store; for people it is the password
  manager. Nobody copies one between them by hand.
- Name it for where it is used: `production/orders/DATABASE_PASSWORD`. One secret per use, never one shared
  by two services.
- Write down beside it who owns it, what stops without it, and how to replace it.
- The program that needs it receives it when it starts, in memory. It isn't in a file in the repository, on
  a command line, in an image or in a log. `.env.example` lists the names with made-up values.
- Prefer a sign-in with nothing stored. Next best is a token that renews itself.
- A new machine proves who it is once, with a code that works one time, and gets its identity from the store.
- Development and tests run on made-up values, so nobody needs a real secret to start working.

## Access lasts 30 days

- Once James approves something, it works for 30 days without asking him again.
- It renews itself before the 30 days are up, wherever the service allows that. James isn't involved.
- Where it can't, he is asked a week ahead, and everything that ends that month is renewed in one sitting.
- A machine's SSH key is the exception. It lasts as long as the machine does.

## Nothing stops by surprise

- **Every agent host tries its own access once a day and at start:** each forge, registry, tool and secret,
  with the settings the agents use. It only tries. It doesn't sign in again or ask anybody anything.
- What it can repair, it repairs. For the rest it opens one `needs-james` issue.
- Certificates, domains and licenses raise that issue a week before they end, unless they renew themselves.

## When access fails

1. Retry once.
2. Record it in the open `needs-james` issue: the host, the service, what it blocks.
3. Carry on with everything that doesn't need it.

Never ask for a person's password, use a person's session, borrow another machine's key, or look for a way
around.

## Taking it away

When a machine, a person or a tool goes, remove its keys, tokens and secrets that day. The list comes from
code, so removing a line removes the access. Once a year, remove whatever nobody can explain.
