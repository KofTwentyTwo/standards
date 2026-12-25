# Swift, iOS and macOS

**Set up:** Swift 6 language mode with complete concurrency checking and warnings as errors. The Xcode
version is pinned in CI. Copy [`.swift-format`](../configs/swift/.swift-format) and
[`.swiftlint.yml`](../configs/swift/.swiftlint.yml).

**Check:** `swift format lint --strict --recursive Sources Tests && swiftlint --strict && swift test`

## Layout differences

Opening braces stay on the same line and conditions have no parentheses; the tools can't do otherwise.
`else` and `catch` still start a new line. Members are separated by one blank line.

## Rules

- Every comment is a flower box, headers too. No `///`. `// MARK:` is allowed, because Xcode reads it.
- No force unwraps and no `try!` outside tests.
- UI code runs on the main actor. Shared mutable state lives in an actor. `@unchecked Sendable` needs
  a comment that explains why it is safe.
- Log with `os.Logger`, and mark personal values private.
- SwiftUI for new screens. Views draw state and hold no business logic.
- Tests use Swift Testing. UI flows use XCTest.

## Apple platforms

- Secrets go in the Keychain, marked for this device only unless they need to sync.
- Ask for a permission when the person uses the feature, not at launch.
- Keep `PrivacyInfo.xcprivacy` and entitlements in step with what the app does, with nothing extra.
- Mac apps are sandboxed where the feature allows, signed with Developer ID and notarized.
- Signing happens on the release runner, never on an agent host.

## Example

```swift
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

import Foundation

//////////////////////////////////////////////////////////////////////////////////////
// Decides whether an order can leave the warehouse.                                //
//                                                                                  //
// The check lives here, rather than in the shipping screen, so that imports follow //
// the same rules as a person tapping Release.                                      //
//////////////////////////////////////////////////////////////////////////////////////
struct OrderReleaseChecker {
   var allowedOpenHolds = 0

   //////////////////////////////////////////////////////////////////////////
   // Returns true when nothing on the order should stop it from shipping. //
   //////////////////////////////////////////////////////////////////////////
   func canRelease(_ order: Order) -> Bool {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if order.customerStatus == .hold {
         return false
      }

      let openHoldList = order.holdList.filter { hold in hold.closedDate == nil }
      return openHoldList.count <= allowedOpenHolds
   }
}
```
