# C# and Windows

**Set up:** the .NET LTS pinned in `global.json`. Copy [`.editorconfig`](../configs/dotnet/.editorconfig)
and [`Directory.Build.props`](../configs/dotnet/Directory.Build.props) to the repository root. Package
versions live in `Directory.Packages.props`, which starts from
[this example](../configs/dotnet/Directory.Packages.props.example), and `packages.lock.json` is committed.

**Check:** `dotnet build -warnaserror && dotnet test && dotnet format --verify-no-changes`

## Rules

- The full house layout applies. Rider keeps the three blank lines between members; the .NET formatter
  can't count them, so check them yourself in other editors.
- Every comment is a flower box, headers too. No `///` and no XML tags.
- Types, methods and constants are `PascalCase`, private fields `_camelCase`, private statics
  `s_camelCase`. One top-level type per file.
- Nullable reference types are on. Use `string`, not `String`, and never `this.` for a member.
- Log through `ILogger` with a template: `"Synced {Repository}"`, never an interpolated string.
- Async methods end in `Async` and take a `CancellationToken` when the work can be long. `async void`
  is only for event handlers.
- Fix an analyzer finding rather than suppress it. If you must, suppress one line and say why.
- Code no test can reach, such as native calls, goes in a thin adapter with no decisions in it.
- Tests use xUnit. Windows UI tests use FlaUI against the built app.

## Windows apps

- WinUI 3 for new apps, WPF where its controls are needed, CommunityToolkit.Mvvm for both.
- For Windows alone, `<App>` holds windows only, `<App>.Core` holds everything testable and
  `<App>.Cli` is optional.
- For [cross-platform apps](../practice/cross-platform-apps.md), put the Windows shell in `windows/`,
  `<App>.Core` in `core/` and `<App>.Cli` in `cli/`. The command hosts the interactive view in `tui/` on
  every desktop.
- Use the `KofTwentyTwo.AppKit` packages for paths, settings, logs, secrets, About and updates.
- Settings and logs live under `%LOCALAPPDATA%\<id>`. Secrets go in Credential Manager. A
  `<ID>_DATA_DIR` variable moves all of it for tests.
- Velopack installs and updates apps per user, on a `stable` or `dev` channel. Services need
  administrator rights, so they use a signed WiX MSI.
- A crash in a window never loses the person's work. A failed update is a message, not a crash.

## Example

```csharp
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

namespace KofTwentyTwo.Orders;


//////////////////////////////////////////////////////////////////////////////////////
// Decides whether an order can leave the warehouse.                                //
//                                                                                  //
// The check lives here, rather than in the shipping window, so that imports follow //
// the same rules as a person clicking Release.                                     //
//////////////////////////////////////////////////////////////////////////////////////
public class OrderReleaseChecker
{
   private readonly int _allowedOpenHolds;



   /////////////////////////////////////////////////
   // Allows no open holds unless told otherwise. //
   /////////////////////////////////////////////////
   public OrderReleaseChecker(int allowedOpenHolds = 0)
   {
      _allowedOpenHolds = allowedOpenHolds;
   }



   //////////////////////////////////////////////////////////////////////////
   // Returns true when nothing on the order should stop it from shipping. //
   //////////////////////////////////////////////////////////////////////////
   public bool CanRelease(Order order)
   {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if(order.CustomerStatus == CustomerStatus.Hold)
      {
         return (false);
      }

      int openHoldCount = order.HoldList.Count(hold => hold.ClosedDate is null);
      return (openHoldCount <= _allowedOpenHolds);
   }
}
```
