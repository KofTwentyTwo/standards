# Kotlin and Android

**Set up:** Kotlin 2 on the JDK named in the build. Copy [`.editorconfig`](../configs/kotlin/.editorconfig),
[`detekt.yml`](../configs/kotlin/detekt.yml) and the
[Gradle settings](../configs/kotlin/build-logic.gradle.kts). Versions live in
`gradle/libs.versions.toml`, lock files are committed, and the wrapper has its checksum.

**Check:** `./gradlew ktlintCheck detekt lint check`. **Fix:** `./gradlew ktlintFormat`

## Layout differences

Opening braces stay on the same line, because a lambda's brace on the next line is a different
program. Members are separated by one blank line, which is all ktlint allows. `if (` keeps its space.

## Rules

- Header comments are banners. Comments in code are flower boxes.
- No `!!`. Use `requireNotNull` with a message, `?:`, or a type that can't be null.
- Give values that come from Java an explicit type at the boundary.
- Start every coroutine in a scope that ends with its owner. Never `GlobalScope`; `runBlocking` only
  in `main` and tests. Inject dispatchers. Rethrow `CancellationException`.
- Every network call has a timeout.
- Libraries turn on explicit API mode.

## Android

- Compose for new screens. State lives in a `ViewModel`; composables draw what they are given.
- Encrypt tokens with a key from the Android Keystore and store only the ciphertext. Don't use
  `EncryptedSharedPreferences` in new code.
- Anything inside the APK is public, API keys included.
- Sign in through the system browser with PKCE, never a web view. Turn off cleartext traffic, and
  keep credentials out of backups.
- Android Lint warnings fail the build.

## Example

```kotlin
/*
 * Copyright (c) 2026 James Maes (KofTwentyTwo)
 * SPDX-License-Identifier: MIT
 */

package com.kof22.orders

/*******************************************************************************
 ** Decides whether an order can leave the warehouse.
 **
 ** The check lives here, rather than in the shipping screen, so that imports follow
 ** the same rules as a person tapping Release.
 *******************************************************************************/
class OrderReleaseChecker(
   private val allowedOpenHolds: Int = 0,
) {
   /*******************************************************************************
    ** Returns true when nothing on the order should stop it from shipping.
    *******************************************************************************/
   fun canRelease(order: Order): Boolean {
      ///////////////////////////////////////////////////////////////////////////
      // a customer on hold blocks every order, so check that before the more  //
      // expensive look through the order's own holds.                         //
      ///////////////////////////////////////////////////////////////////////////
      if (order.customerStatus == CustomerStatus.HOLD) {
         return false
      }

      val openHoldCount = order.holdList.count { hold -> hold.closedDate == null }
      return openHoldCount <= allowedOpenHolds
   }
}
```
