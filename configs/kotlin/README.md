# Kotlin

Implements the [Kotlin profile](../../standards/coding/kotlin.md), for JVM and Android
repositories such as `QRun-IO/qqq-android`.

| File | Copy to | Purpose |
| --- | --- | --- |
| [`.editorconfig`](.editorconfig) | repository root | ktlint and IDE layout: `ktlint_official` style at 3-space indentation, no line limit, no wildcard imports, trailing commas. Its `[*.{kt,kts}]` section is also in [`../editorconfig/.editorconfig`](../editorconfig) for polyglot repositories |
| [`detekt.yml`](detekt.yml) | `config/detekt/detekt.yml` | detekt on top of its defaults: no issues allowed, KDoc on public API, null-safety and coroutine rules, no console output or `printStackTrace()`, no deprecated `security-crypto`, no wildcard imports |
| [`build-logic.gradle.kts`](build-logic.gradle.kts) | each module's `build.gradle.kts`, or a `build-logic/` convention plugin | Kotlin 2 compiler warnings as errors and strict JSR-305 nullability, dependency locking in strict mode, detekt wiring, the Kover coverage gate, and Android Lint settings |

Braces stay on the same line in Kotlin (K22-CODE-KT-02).

## Use

1. Copy `.editorconfig` to the repository root (or merge its `[*.{kt,kts}]` section).
2. Copy `detekt.yml` to `config/detekt/detekt.yml`.
3. Add the detekt, ktlint (`org.jlleitschuh.gradle.ktlint`), and Kover plugins to
   `gradle/libs.versions.toml`, then apply `build-logic.gradle.kts` to every module.
4. Lock everything once and commit the lock files:

   ```bash
   ./gradlew dependencies --write-locks
   ```

   Lock the settings and build-script classpath too, in `settings.gradle.kts`:

   ```kotlin
   buildscript {
      configurations.classpath {
         resolutionStrategy.activateDependencyLocking()
      }
   }
   ```

5. Run the gates the way CI does:

   ```bash
   ./gradlew --no-daemon ktlintCheck detekt check koverVerify
   ./gradlew --no-daemon detektMain detektTest   # type-resolving rules (JVM)
   ./gradlew --no-daemon lint                     # Android
   ```

On Gitea, call the shared `gradle.yaml` (or `android.yaml`) workflow from
`KofTwentyTwo/ci-workflows` with those commands, plus `security.yaml` for the
[portable security gates](../../standards/ci-cd.md#portable-security-gates); Trivy and
OSV-Scanner read the committed `gradle.lockfile` files.

The ktlint CLI works without Gradle:

```bash
ktlint "**/*.kt" "**/*.kts"          # check
ktlint --format "**/*.kt" "**/*.kts" # fix
```

## IDEs

- **IntelliJ IDEA and Android Studio** read `.editorconfig` directly (*Settings → Editor
  → Code Style → Enable EditorConfig support*). Install the *ktlint* plugin in
  *Distract free* mode and the *detekt* plugin pointed at `config/detekt/detekt.yml`;
  turn on *Actions on Save → Reformat code*. See [`../intellij`](../intellij) for the
  copyright profile.
- **VS Code:** the Kotlin extension formats with ktlint; see [`../vscode`](../vscode).

## Verified

ktlint 1.5.0 (CLI) with this `.editorconfig`: a 3-space Kingsrook-style file passes; a
file with 4-space indentation and a wildcard import fails with 6 violations. detekt
1.23.8 (CLI, `--build-upon-default-config`, config validation on): `detekt.yml`
validates, the same passing file is clean, and a file with an undocumented public class
and function and a wildcard import fails on all three; type-resolving rules (`ForbiddenMethodCall`,
`UnsafeCallOnNullableType`) need the Gradle `detektMain` task and were not exercised.
`build-logic.gradle.kts` follows the documented Kotlin Gradle plugin, detekt, and Kover
0.9 APIs and was not run here (no Gradle installation).
