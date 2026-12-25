//////////////////////////////////////////////////////////////////////////////////////////
// KofTwentyTwo Kotlin build settings.                                                  //
// Add to each module's build.gradle.kts, or to a convention plugin in build-logic/.    //
// Plugin and library versions come from gradle/libs.versions.toml:                     //
//                                                                                      //
//    plugins {                                                                         //
//       alias(libs.plugins.kotlin.jvm)       // or kotlin.android with com.android.*   //
//       alias(libs.plugins.detekt)           // io.gitlab.arturbosch.detekt 1.23.x     //
//       alias(libs.plugins.ktlint)           // org.jlleitschuh.gradle.ktlint          //
//       alias(libs.plugins.kover)            // org.jetbrains.kotlinx.kover            //
//    }                                                                                 //
//                                                                                      //
// `./gradlew check` then fails on any compiler warning, ktlint or detekt finding, or a //
// coverage gate miss, locally and in CI.                                               //
//////////////////////////////////////////////////////////////////////////////////////////

kotlin {
   jvmToolchain(21)
   /////////////////////////////////////////////////////////////////////////
   // Libraries: every public declaration states its visibility and type. //
   // explicitApi()                                                       //
   /////////////////////////////////////////////////////////////////////////
   compilerOptions {
      allWarningsAsErrors.set(true)
      freeCompilerArgs.addAll("-Xjsr305=strict")
   }
}

///////////////////////////////////////////////////////////////////////////////////////////
// Every configuration locked; CI fails if a lock file is stale.                         //
// Update locks only in a dependency-update change: ./gradlew dependencies --write-locks //
///////////////////////////////////////////////////////////////////////////////////////////
dependencyLocking {
   lockAllConfigurations()
   lockMode.set(LockMode.STRICT)
}

/////////////////////////////////////////////////
// Detekt on top of its defaults, no baseline. //
/////////////////////////////////////////////////
detekt {
   buildUponDefaultConfig = true
   config.setFrom(rootProject.files("config/detekt/detekt.yml"))
}

/////////////////////////////////////////////////////////////////////////////////////////
// detekt 1.23 runs on the Kotlin compiler it was built with; keep that version on the //
// detekt classpath when the project uses a newer Kotlin.                              //
/////////////////////////////////////////////////////////////////////////////////////////
configurations.matching { it.name == "detekt" }.configureEach {
   resolutionStrategy.eachDependency {
      if (requested.group == "org.jetbrains.kotlin") {
         useVersion(io.gitlab.arturbosch.detekt.getSupportedKotlinVersion())
      }
   }
}

/////////////////////////////////////////////////////////////////////////////////////////
// The whole module stays above this. CI checks the lines a change touches on its own. //
/////////////////////////////////////////////////////////////////////////////////////////
kover {
   reports {
      verify {
         rule {
            minBound(75)
         }
      }
   }
}

////////////////////////////////////////
// Android modules:                   //
//                                    //
//    android {                       //
//       lint {                       //
//          warningsAsErrors = true   //
//          abortOnError = true       //
//          checkReleaseBuilds = true //
//       }                            //
//    }                               //
////////////////////////////////////////
