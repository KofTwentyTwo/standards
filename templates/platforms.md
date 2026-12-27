# {{Product}} on each platform

{{Copy to docs/platforms.md and link it from the root README. Replace the examples with supported
tasks. Give a reason for each unavailable task. Link to each project's build and test instructions.}}

## What works where

| Task | Windows | macOS | Linux | iPhone and iPad |
| --- | --- | --- | --- | --- |
| Open a file | Window, terminal, command | Window, terminal, command | Window, terminal, command | Files, in-app command, Shortcut |
| Read a pipe | Command | Command | Command | Unavailable in the app sandbox |

## One task from start to finish

{{Repeat for each main task. Describe the input, expected result and what changes on disk.}}

- Window or touch action and keyboard shortcut — {{steps}}
- Interactive terminal — {{command, keys, cancel and quit}}
- Script — {{command, input, exact output and exit status on success and failure}}
- Mobile automation — {{Shortcut inputs, permissions and result}}
- Shared examples — {{links to ordinary, malformed and denied cases and the tests that use them}}

## Build and distribution

| Target and minimum version | Engine and host | Build and test | Package, channel and update method |
| --- | --- | --- | --- |
| {{Operating system and processor}} | {{Link to decision and code}} | {{Link to commands}} | {{Installation and verification guide}} |

## Checks for a new platform or a move

- [ ] Each supported interface passes the same examples and a real user journey on the target.
- [ ] Keyboard, screen reader, themes, offline use and recovery work where supported.
- [ ] Scripts work with redirected streams. Interrupting the terminal leaves it usable.
- [ ] Settings, secrets and file permissions stay within the user's account and chosen channel.
- [ ] Fresh installs and upgrades preserve existing data, associations, command names and update paths.
- [ ] The previous release can recover from a failed migration, or the recovery procedure has been tested.
- [ ] Before retirement, the source history can be restored, open work is accounted for and old links work.
