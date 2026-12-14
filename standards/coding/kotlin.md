# Kotlin profile

The [Kingsrook coding standard](README.md) applied to Kotlin, for JVM libraries and
services and for Android applications such as `QRun-IO/qqq-android`. Requirement IDs
are `K22-CODE-KT-NN`. Configuration: [`configs/kotlin/`](../../configs/kotlin).

## Tooling

| Concern | Tool | Version policy |
| --- | --- | --- |
| Language | Kotlin 2.x (K2 compiler) | Kotlin Gradle plugin pinned in the version catalog |
| JDK | Java 21 LTS toolchain (Android: the JDK the Android Gradle Plugin requires, 17 or later) | `kotlin { jvmToolchain(21) }` |
| Build | Gradle 8.x or later, Kotlin DSL (`*.gradle.kts`), version catalog `gradle/libs.versions.toml` | Wrapper committed with `distributionSha256Sum` |
| Formatter and layout | [ktlint](https://pinterest.github.io/ktlint/) 1.x, `ktlint_official` code style, configured by [`.editorconfig`](../../configs/kotlin/.editorconfig) | pinned (Gradle plugin or CLI) |
| Static analysis | [detekt](https://detekt.dev/) 1.23.x with [`detekt.yml`](../../configs/kotlin/detekt.yml) | pinned in the version catalog |
| Android analysis | Android Lint, `warningsAsErrors` | Android Gradle Plugin version |
| Tests | JUnit 5 (JVM) or JUnit 4 (Android instrumented), `kotlin.test`, `kotlinx-coroutines-test`; Robolectric and Compose UI tests on Android | pinned in the version catalog |
| Coverage | [Kover](https://github.com/Kotlin/kotlinx-kover) (preferred) or JaCoCo | pinned in the version catalog |
| Security | CodeQL `java-kotlin` (`security-extended`), Trivy and OSV-Scanner over the Gradle lock files | shared workflows |

## Requirements

**K22-CODE-KT-01 (MUST)** `ktlint` passes with the KofTwentyTwo
[`.editorconfig`](../../configs/kotlin/.editorconfig) section: `ktlint_official` code
style, **3-space indentation**, no practical line limit (K22-CODE-08), no wildcard
imports (K22-CODE-14), and trailing commas on declarations and call sites.
*Verified by:* `ktlintCheck` (Gradle) or `ktlint` (CLI) in CI.

**K22-CODE-KT-02 (MUST)** Deviation: opening braces stay on the same line, and members
are separated by one blank line. In Kotlin a lambda's opening brace on the next line is
a *different program* (`run\n{ ... }` passes no trailing lambda), so next-line braces
cannot be enforced or even written safely; ktlint also caps consecutive blank lines at
one. Every non-layout Kingsrook rule still applies.

**K22-CODE-KT-03 (MUST)** `detekt` passes with [`detekt.yml`](../../configs/kotlin/detekt.yml)
built on detekt's default configuration, with `maxIssues: 0` and warnings as errors. A
baseline file is allowed only while an exception in the
[register](../../exceptions/register.md) covers it.
*Verified by:* `./gradlew detekt` in CI.

**K22-CODE-KT-04 (MUST)** The build uses Kotlin 2.x and treats every compiler warning as
an error (`allWarningsAsErrors = true`, the Gradle form of `-Werror`), in every module
and source set, including tests. Libraries also enable explicit API mode
(`explicitApi()`), so every public declaration states its visibility and type.
*Verified by:* the build configuration
([`build-logic.gradle.kts`](../../configs/kotlin/build-logic.gradle.kts)).

**K22-CODE-KT-05 (MUST)** Null safety is strict:

- no `!!` in production code (detekt `UnsafeCallOnNullableType`); use `requireNotNull`,
  `checkNotNull`, `?:` with a meaningful failure, or a type that cannot be null;
- Java interop is strict (`-Xjsr305=strict`), so annotated Java types are never
  platform types; unannotated platform values are given an explicit nullable type at
  the boundary;
- no unchecked casts of nullable values (`as` on a nullable value goes through `as?`
  and handles `null`);
- `lateinit` only for values injected by a framework or set in a test's setup.

*Verified by:* detekt (`UnsafeCallOnNullableType`, `UnsafeCast`,
`MapGetWithNotNullAssertionOperator`); the compiler options.

**K22-CODE-KT-06 (MUST)** Coroutines follow structured concurrency:

- every coroutine is launched in a scope that owns its lifetime (`viewModelScope`,
  `lifecycleScope`, a scope bound to a component that is cancelled with it, or
  `coroutineScope`/`supervisorScope` inside a suspend function); never `GlobalScope`;
- `runBlocking` appears only in `main` functions and tests (`runTest`);
- dispatchers are injected, never hard-coded, so tests replace them;
- `CancellationException` is never swallowed: `catch (e: Exception)` around suspending
  calls rethrows it, and `runCatching` is not used around suspending calls;
- blocking I/O runs on an injected I/O dispatcher, and every network or long-running
  call has a timeout.

*Verified by:* detekt `coroutines` rules (`GlobalCoroutineUsage`, `InjectDispatcher`,
`SleepInsteadOfDelay`, `RedundantSuspendModifier`) and `TooGenericExceptionCaught`;
review.

**K22-CODE-KT-07 (MUST)** Gradle builds are reproducible:

- dependency locking is on for every configuration (`dependencyLocking {
  lockAllConfigurations() }` in every project, including `buildscript` and settings
  plugins) and the lock files (`gradle.lockfile`, `settings-gradle.lockfile`) are
  committed ([`K22-REPO-09`](../repository.md#required-files)); CI never writes locks;
- versions live in `gradle/libs.versions.toml`; no dynamic (`+`, `latest.release`) or
  `SNAPSHOT` versions outside `develop` builds of first-party modules;
- the Gradle wrapper is committed with `distributionSha256Sum`, and CI validates the
  wrapper JAR checksum before building;
- dependency verification metadata (`gradle/verification-metadata.xml`, SHA-256) is
  committed for Product applications.

*Verified by:* conformance checker (lock file next to every Gradle build); the build
(`--dependency-verification strict`); Trivy and OSV-Scanner read the lock files.

**K22-CODE-KT-08 (MUST)** Coverage is measured with Kover (or JaCoCo where a module
already uses it) and gated in CI at the levels of
[`K22-TEST-10`](../testing.md#coverage), merged across modules, with generated code
(Compose previews, Hilt/Dagger components, data-binding, `BuildConfig`, `R`) excluded
by annotation or class filter, never by excluding real source.
*Verified by:* `./gradlew koverVerify` (or `jacocoTestCoverageVerification`) in CI.

**K22-CODE-KT-09 (MUST)** Credentials and secrets on Android are protected by the
platform:

- tokens, refresh tokens, and keys are encrypted with an AES-GCM key generated in the
  **Android Keystore** (non-exportable, hardware-backed where the device offers
  StrongBox or a TEE, `setUserAuthenticationRequired` where the flow allows it), and
  only the ciphertext is stored (DataStore or a private file);
- the deprecated `androidx.security:security-crypto` `EncryptedSharedPreferences`
  and `EncryptedFile` are not used in new code;
- no secret is stored in plain `SharedPreferences`, files, databases, logs, crash
  reports, `BuildConfig` fields, resources, or the APK; API keys that must ship are
  treated as public and scoped server-side;
- credential stores are excluded from backup (`android:dataExtractionRules` /
  `android:fullBackupContent`), cleartext traffic is disabled by the network security
  configuration, and OAuth sign-in uses the system browser (Custom Tabs) with PKCE,
  never an embedded WebView.

JVM services read secrets from the platform secret store at run time, never from the
repository ([`K22-REPO-04`](../repository.md#required-files)).
*Why:* a phone is lost, rooted, or backed up; only Keystore-held keys survive that.
*Verified by:* review; detekt `ForbiddenImport` (security-crypto); Android Lint
(`AllowBackup`, `HardcodedDebugMode`, `SetJavaScriptEnabled`); gitleaks.

**K22-CODE-KT-10 (MUST)** No `println`, `print`, `System.out`/`System.err`, or
`printStackTrace()` in production code. Logging is structured key/value through the
project's logger (SLF4J 2 fluent API on the JVM; a single logging facade on Android whose
release build drops debug output), and never logs secrets, tokens, or personal data.
*Verified by:* detekt `ForbiddenMethodCall` and `PrintStackTrace`.

**K22-CODE-KT-11 (MUST)** Header comments (K22-CODE-09) are KDoc (`/** ... */`) on every
public and protected class, function, and property, because Dokka and the IDE read only
KDoc. Explanatory comments inside bodies use the flower-box shape.
*Verified by:* detekt `UndocumentedPublicClass`, `UndocumentedPublicFunction`,
`UndocumentedPublicProperty`.

**K22-CODE-KT-12 (SHOULD)** Android Lint runs with `warningsAsErrors = true` and
`abortOnError = true` on every variant that ships, with a lint baseline only while an
exception covers it.
*Verified by:* `./gradlew lint` in CI.

## Commands

| Where | Command |
| --- | --- |
| Local fix | `./gradlew ktlintFormat` (or `ktlint --format "**/*.kt" "**/*.kts"`) |
| Local and CI check | `./gradlew --no-daemon ktlintCheck detekt check` |
| Android | `./gradlew --no-daemon lint testDebugUnitTest` (plus `connectedCheck` on an emulator job) |
| Coverage gate | `./gradlew --no-daemon koverVerify koverXmlReport` |
| Update locks | `./gradlew dependencies --write-locks` (in a dependency-update PR only) |
