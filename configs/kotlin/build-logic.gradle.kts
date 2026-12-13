// KofTwentyTwo Kotlin build settings (K22-CODE-KT-03, -04, -05, -07, -08).
// Add to each module's build.gradle.kts, or to a convention plugin in build-logic/.
// Plugin and library versions come from gradle/libs.versions.toml:
//
//    plugins {
//       alias(libs.plugins.kotlin.jvm)       // or kotlin.android with com.android.*
//       alias(libs.plugins.detekt)           // io.gitlab.arturbosch.detekt 1.23.x
//       alias(libs.plugins.ktlint)           // org.jlleitschuh.gradle.ktlint
//       alias(libs.plugins.kover)            // org.jetbrains.kotlinx.kover
//    }
//
// `./gradlew check` then fails on any compiler warning, ktlint or detekt finding, or a
// coverage gate miss, locally and in CI.

kotlin {
   jvmToolchain(21)
   // Libraries: every public declaration states its visibility and type (K22-CODE-KT-04).
   // explicitApi()
   compilerOptions {
      allWarningsAsErrors.set(true)
      freeCompilerArgs.addAll("-Xjsr305=strict")
   }
}

// K22-CODE-KT-07: every configuration locked; CI fails if a lock file is stale.
// Update locks only in a dependency-update change: ./gradlew dependencies --write-locks
dependencyLocking {
   lockAllConfigurations()
   lockMode.set(LockMode.STRICT)
}

// K22-CODE-KT-03: detekt on top of its defaults, no baseline.
detekt {
   buildUponDefaultConfig = true
   config.setFrom(rootProject.files("config/detekt/detekt.yml"))
}

// detekt 1.23 runs on the Kotlin compiler it was built with; keep that version on the
// detekt classpath when the project uses a newer Kotlin.
configurations.matching { it.name == "detekt" }.configureEach {
   resolutionStrategy.eachDependency {
      if (requested.group == "org.jetbrains.kotlin") {
         useVersion(io.gitlab.arturbosch.detekt.getSupportedKotlinVersion())
      }
   }
}

// K22-CODE-KT-08: coverage gate (K22-TEST-10). Libraries and UI-free core modules
// require 100%; diff coverage (80%) is gated by CI on the merged report.
kover {
   reports {
      verify {
         rule {
            minBound(100)
         }
      }
   }
}

// Android modules (K22-CODE-KT-12):
//
//    android {
//       lint {
//          warningsAsErrors = true
//          abortOnError = true
//          checkReleaseBuilds = true
//       }
//    }
