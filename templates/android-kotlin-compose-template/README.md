# Kotlin + Jetpack Compose template

This is the canonical starter template used by `scripts/local/create-android.sh`.
The generator substitutes project-specific values and initializes an app repository.

## Ownership

- Local editing covers Kotlin source and project configuration: Gradle build files,
  manifest, resources, and `gradle.properties`.
- Git stores that source and configuration.
- Colab installs the Android toolchain, generates the Gradle Wrapper, resolves
  dependencies, builds the app, and produces the APK.
- The template intentionally contains no `gradlew`, `gradlew.bat`, `gradle/`,
  `local.properties`, build output, or Colab runtime state.

The generated wrapper is ignored by Git and exists only in the disposable Colab
checkout. Do not run the local generator as a build step.

## Generator values

`create-android.sh` replaces the application name, package and application IDs,
package directory, and minimum, target, and compile SDK values in the project files.

SDK values must satisfy minimum API <= target API <= compile API.

## Toolchain configuration

The build configuration pins Android Gradle Plugin 9.3.1, Kotlin/Compose
compiler plugin 2.4.10, and Compose BOM 2026.08.00. Colab generates a Gradle
9.5.0 wrapper and installs Android API 37.0 (`platforms;android-37.0`) plus
Build Tools 36.0.0. API 37's SDK Manager package uses the `37.0` suffix even
though the project's `compileSdk` and `targetSdk` values are `37`.
