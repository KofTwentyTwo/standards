# Access

How machines, SSH keys and secrets are set up, so that everything works without asking and nothing is
shared. Real names and addresses stay in the private infrastructure repository.

## Machines

| Kind | Signs in as | Holds | Can reach |
| --- | --- | --- | --- |
| Person's computer | That person | Personal keys, in the password manager | What that person may |
| Agent host | The agent account, no administrator rights | Its own key and narrow tokens | The forge, package registries, the internet |
| Build runner | The forge | One job's secrets, while it runs | What a build needs |
| Release runner | The forge, for `v*` tags only | Signing and publishing | Registries and stores |
| Server or cluster | Its services; James over the VPN | Its own services' secrets | Named neighbors only |

- Every machine is built from code and can be replaced. Nothing is installed by hand and remembered.
- Every machine has automatic updates, a firewall, disk encryption, correct time and monitoring.
- A machine does one of these jobs. An agent host is never also a release runner.

## SSH

- Keys are Ed25519. One per person per computer, and one per machine. A key never moves; a new machine gets
  a new key.
- Personal keys live in the password manager and ask for approval. **A machine's key is a file on that
  machine,** readable by one account, with no passphrase, because nobody is there to type it. It opens one
  account with few rights, so losing it costs little and removing it takes a minute.
- Name a key for its owner and machine, and list it on the forge under that name.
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
- Prefer a sign-in with nothing stored. Next best is a token that renews itself. Anything else ends within
  90 days.
- A new machine proves who it is once, with a code that works one time, and gets its identity from the store.
- Development and tests run on made-up values, so nobody needs a real secret to start working.

## Nothing expires by surprise

- **Every agent host tests its own access each day and at start:** each forge, registry, tool and secret,
  using the same settings the agents use, without prompting.
- What it can repair, it repairs. For the rest it opens one `needs-james` issue.
- Anything that ends, whether a token, a certificate, a domain or a license, raises that issue two weeks
  before.

## When access fails

1. Retry once.
2. Record it in the open `needs-james` issue: the host, the service, what it blocks.
3. Carry on with everything that doesn't need it.

Never ask for a person's password, use a person's session, borrow another machine's key, or look for a way
around.

## Taking it away

When a machine, a person or a tool goes, remove its keys, tokens and secrets that day. The list comes from
code, so removing a line removes the access. Once a year, remove whatever nobody can explain.
