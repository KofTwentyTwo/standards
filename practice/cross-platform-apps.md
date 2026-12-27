# Cross-platform apps

Keep the desktop and mobile editions of a product in one repository. People should get the
same result from the same action whether they use a window, a terminal or a shortcut.

Use these defaults for new cross-platform desktop apps and ports. Existing apps keep working
layouts and engines. Map them to these roles when adding a platform. Record lasting [differences](../CORE.md#doing-it-differently).

Start with [the repository instructions](../README.md#start-a-repository). Keep the reading
instruction in `AGENTS.md`. See [what the checker recognizes](repositories.md#cross-platform-apps).

## Where things go

Put the app at the root, or under `app/` when the product also includes a site or hardware.
Create a folder when it has a consumer. Keep documentation, common tools and workflows at the root.

| Folder | Role and KofTwentyTwo default |
| --- | --- |
| `core/` | Product rules, validation, operations and results, independent of any screen |
| `windows/` | [C# and WinUI 3](../code/csharp.md) with KofTwentyTwo AppKit |
| `apple/` | [Swift packages](../code/swift.md) shared by both Apple apps |
| `macos/`, `ios/` | SwiftUI for Mac and a universal iPhone and iPad app |
| `linux/` | [C++](../code/cpp.md) and Qt 6 Widgets |
| `cli/`, `tui/` | Command-line interface (CLI) and interactive terminal interface (TUI) in one .NET executable |
| `shared/` | Input files with expected results, format definitions, design tokens and artwork |

Check [licenses](changes.md#dependencies), including each Qt module. Record required exceptions.

## One operation, several interfaces

Reuse the engine. Windows and terminal clients call a .NET core directly. Swift and Qt call
the core in process through a versioned C interface. For new logic shared across languages,
prefer a C++ library behind that interface, with a .NET wrapper for managed clients. Keep
logic used only by managed clients in .NET.

Specify ownership, sizes, errors and threading. Test version mismatches and each binding.
If an existing engine cannot run in a host, [record why](writing.md#decisions) before implementing
that operation locally. Share Apple implementations through `apple/`. Run identical examples
against every implementation.

Keep presentation outside the engine. Hosts supply files, permissions, credentials, devices,
clocks and notifications. Share settings names, defaults and format versions. Each platform owns
storage and updates.

List supported tasks and exceptions in [the platform guide](../templates/platforms.md).
Use platform controls and shortcuts. Follow [Apps](apps.md) for accessibility and feedback.
Expose the same operations, cancellation and errors wherever the task is supported.

## Terminal and automation

- Desktop apps offer a graphical interface (GUI), TUI and CLI. Publish the command for each
  supported desktop. It runs without opening a window unless asked.
- Document the default action. Provide `--help`, `--version` and an explicit way to start the TUI.
  Accept `-` for standard input where an operation reads a stream.
- Write results to standard output and diagnostics to standard error. Document exit codes.
  Zero means success. Keep machine output stable and test it through a pipe.
- With redirected input or output, skip automatic interaction, prompts, color and cursor movement.
  Report missing required input. Escape control characters in untrusted text shown in a terminal.
- The TUI supports keyboard navigation, help, resize and cancellation. Restore the terminal on exit,
  including errors and interrupts.
- On iPhone and iPad, offer commands and keyboard navigation inside the app. Expose suitable actions
  through Shortcuts. Use the same permission checks as the GUI. Never run arbitrary shell input.

## Proving it works

List minimum system versions, processors and build commands. Test the oldest supported system and
the current one before release. Keep stronger project coverage requirements in place.

Use [shared pipelines](pipelines.md) and [test](testing.md) each supported host on its platform.
A change to shared behavior runs every consumer's examples, including invalid input and denied access.
Test a real journey through each interface. Update the [threat model](security.md#threat-model)
when adding an entry point.

Use one [release](releases.md) version for the product. Track store build numbers and availability separately.
Use Windows installers and portable packages, a notarized Mac app, Linux distribution packages
and store builds for mobile. Document how to install the desktop command alongside the app.
Verify the actual packages, including upgrades and command discovery. Keep identifiers,
settings, signing identities and update channels stable across moves. Verify history, open work,
licenses, redirects and recovery before archiving a predecessor.
