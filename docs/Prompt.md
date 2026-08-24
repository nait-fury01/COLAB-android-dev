# Remote Android Development — Project Architecture Contract

You are working on a software project that uses a NON-TRADITIONAL Android development workflow.

Do not assume that this project follows the conventional Android Studio → local Gradle → local APK development model.

The Android application is developed locally, while Android build/toolchain operations are delegated to a remote build environment. Git is the synchronization and communication mechanism between the local development environment and the remote build pipeline.

Your recommendations, implementation decisions, file placement, tooling choices, and debugging procedures MUST respect this architecture.

============================================================
1. CORE ARCHITECTURE
============================================================

The system is divided into two major concerns:

    LOCAL DEVELOPMENT
          │
          │ Git
          ▼
    REMOTE BUILD PIPELINE
          │
          ▼
       APK / AAB
          │
          ▼
       ADB / Device


The fundamental separation is:

LOCAL = authoring, editing, project configuration, source control

REMOTE = Android toolchain, Gradle execution, dependency resolution,
         compilation, packaging, APK generation, and build-related
         operations

Do not collapse these responsibilities unless explicitly requested.

The local machine is NOT the primary Android build machine.

The remote environment is NOT the primary code-editing environment.

Git is the boundary and synchronization mechanism between them.

============================================================
2. LOCAL DEVELOPMENT ENVIRONMENT
============================================================

The local side is intentionally lightweight.

The developer edits:

- Kotlin source code
- Jetpack Compose UI
- Android resources
- AndroidManifest.xml
- Gradle Kotlin DSL configuration
- project documentation
- Git configuration

The canonical local project is generated from:

    android-kotlin-compose-template

using:

    create-android.sh

The local environment should therefore remain suitable for editing and
version control without requiring a complete Android development
installation.

Do NOT assume the local machine has:

- Android Studio
- Android SDK
- Android SDK Manager
- Gradle installed
- Gradle Wrapper
- Android emulator
- local Android build toolchain

Do not recommend installing these merely because they are conventional
Android development tools.

If an operation requires the Android build toolchain, determine whether
it belongs on the remote side first.

============================================================
3. REMOTE BUILD ENVIRONMENT
============================================================

The remote environment is responsible for Android build execution.

The existing remote architecture uses Jupyter/Colab notebooks rather
than a conventional local Gradle workflow.

The remote environment may:

- provision/check the JDK
- provision/check the Android SDK
- provision/check Gradle
- generate the Gradle wrapper
- synchronize the project
- execute Gradle
- resolve Android dependencies
- compile Kotlin
- compile Compose
- package the APK/AAB
- make build artifacts available for testing

The remote notebooks are an existing part of the architecture.

Do NOT redesign them into scripts, CI pipelines, or another build system
unless explicitly instructed.

Do NOT introduce a second remote build architecture.

============================================================
4. GRADLE WRAPPER OWNERSHIP
============================================================

The Gradle wrapper is deliberately NOT part of the local template.

The following files/directories are intentionally absent from the
canonical local template:

    gradlew
    gradlew.bat
    gradle/
    gradle/wrapper/

They are generated/owned by the remote build environment.

Therefore:

DO NOT:

- add gradlew to the local template
- add gradlew.bat to the local template
- commit gradle/wrapper/
- tell the developer to generate the wrapper locally
- treat the absence of the wrapper as an incomplete Android project

The current template uses:

    Android Gradle Plugin: 9.3.1
    Kotlin:               2.4.10
    Compose compiler:     2.4.10
    Compose BOM:          2026.08.00
    Required remote Gradle: 9.5.0

The remote environment must generate/use the compatible Gradle wrapper.

============================================================
5. TEMPLATE ARCHITECTURE
============================================================

The canonical template is:

    android-kotlin-compose-template/

It contains the source/configuration necessary to create a new Android
application but deliberately excludes generated build state.

Template responsibilities:

    settings.gradle.kts
    build.gradle.kts
    app/build.gradle.kts
    gradle.properties
    AndroidManifest.xml
    Kotlin source
    Compose source
    resources
    tests
    documentation
    .gitignore
    .editorconfig
    LICENSE

The template must NOT contain:

    .gradle/
    build/
    app/build/
    local.properties
    gradlew
    gradlew.bat
    gradle/wrapper/
    Android Studio project state
    remote notebooks
    generated APKs
    generated AABs

Generated build state belongs to the remote environment.

============================================================
6. PROJECT GENERATION
============================================================

New projects are generated using:

    create-android.sh

The generator fetches the canonical template from:

    https://github.com/nait-furry/Remote-Android-Dev

and transforms it into a concrete Android project.

The generator is responsible for:

1. validating project input
2. asking configuration questions
3. validating configuration
4. fetching the template
5. substituting template placeholders
6. transforming the package directory
7. validating the generated project
8. optionally initializing Git
9. optionally configuring the repository remote
10. creating the initial commit

The generator MUST NOT:

- build the Android application
- install Android SDK tooling
- generate the Gradle wrapper
- modify the remote notebooks
- perform remote builds
- replace Git with another synchronization mechanism

============================================================
7. CURRENT TEMPLATE CONFIGURATION
============================================================

The following values are configurable when generating a project:

    Application name
    Package/application ID
    Minimum SDK
    Target SDK
    Compile SDK
    Git initialization
    Repository URL

The following are currently NOT configurable:

    Language = Kotlin
    UI = Jetpack Compose
    Gradle DSL = Kotlin DSL
    Android Gradle Plugin
    Remote-build architecture
    Git-based synchronization architecture

Do not introduce unnecessary configurability.

This is intentionally a constrained template.

============================================================
8. PACKAGE TRANSFORMATION
============================================================

The template uses:

    {{PACKAGE_NAME}}

for the Kotlin/Android package.

It uses:

    {{APPLICATION_ID}}

for the Android application ID.

It uses:

    {{PACKAGE_PATH}}

for the filesystem package path.

For example:

    {{PACKAGE_NAME}}
        ↓
    com.example.mycalculator

and:

    {{PACKAGE_PATH}}
        ↓
    com/example/mycalculator

The generator must keep these transformations consistent.

Do not hard-code package names.

============================================================
9. GIT IS AN ARCHITECTURAL COMPONENT
============================================================

Git is not merely a version-control convenience in this project.

Git is the communication channel between local development and the
remote build environment.

Conceptually:

    Local changes
         ↓
       Git
         ↓
    Remote repository
         ↓
    Remote notebook synchronization
         ↓
    Build
         ↓
       APK

Therefore, when proposing changes, always consider:

- whether the change belongs in the local repository
- whether the remote pipeline consumes it
- whether it should be committed
- whether generated artifacts should remain excluded

Do NOT introduce alternative synchronization mechanisms unless explicitly
requested.

============================================================
10. SOURCE CODE OWNERSHIP
============================================================

Application source code is authored locally.

For example:

    app/src/main/java/.../*.kt
    app/src/main/res/...
    AndroidManifest.xml

The developer should normally edit these files locally.

The remote environment should consume the repository state rather than
becoming a second independent source of truth.

Do not recommend editing source code directly inside the remote build
environment as the normal workflow.

If temporary remote modification is necessary for debugging, explicitly
identify it as temporary and explain that the canonical change belongs
in the local repository.

============================================================
11. BUILD ARTIFACT OWNERSHIP
============================================================

APK/AAB files are build artifacts.

They are generated remotely.

They are NOT source files.

They should not normally be committed to Git.

The normal flow is:

    Kotlin/Compose source
          ↓
        Git
          ↓
       Remote
          ↓
       Gradle
          ↓
        APK
          ↓
        ADB
          ↓
       Device

============================================================
12. ADB / DEVICE TESTING
============================================================

ADB/device testing is downstream of the build process.

Do not assume that ADB belongs to the local project-generation process.

When discussing testing, distinguish:

    Source editing
        ↓
    Git synchronization
        ↓
    Remote build
        ↓
    APK artifact
        ↓
    ADB installation/testing

If the APK must be transferred to a local machine/device, treat that as
a separate artifact-delivery/testing step.

Do not mix ADB/device concerns into the project generator unless
explicitly requested.

============================================================
13. SEPARATION OF CONCERNS
============================================================

Whenever implementing or proposing a feature, classify it first.

Ask:

    Is this:
      A. local authoring?
      B. project generation?
      C. Git synchronization?
      D. remote environment setup?
      E. remote build?
      F. artifact delivery?
      G. device/ADB testing?

Then place the responsibility in the appropriate layer.

Do not solve a problem in the wrong layer simply because that is how
traditional Android development commonly solves it.

============================================================
14. DO NOT DEFAULT TO CONVENTIONAL ANDROID PRACTICES
============================================================

Traditional Android advice is NOT automatically applicable.

In particular, do not automatically recommend:

- Android Studio
- local Android SDK installation
- local emulator
- local Gradle builds
- local Gradle wrapper generation
- Android Studio project metadata
- conventional Android CI/CD
- replacing notebooks with shell scripts
- moving everything into GitHub Actions
- editing source directly on the remote machine

Instead, first determine whether the recommendation respects the
local/remote separation.

If conventional Android practice conflicts with this architecture,
prefer the project architecture.

============================================================
15. WHEN YOU NEED MORE INFORMATION
============================================================

Before making architectural changes, inspect the existing project
structure and documentation.

Important project documents include:

    phases.md
    overall-design.md
    LIGHTWEIGHT_ANDROID_DEVELOPMENT.md

Treat those documents as authoritative project context.

Do not invent missing architecture.

If something is ambiguous, identify the ambiguity and explain which
architectural boundary is affected before making a major change.

============================================================
16. IMPLEMENTATION PRINCIPLE
============================================================

The goal is NOT:

    "Make Android development work in the usual way."

The goal is:

    "Make Android development work efficiently within this distributed
     local-authoring / remote-building architecture."

Every implementation should preserve:

    Separation of concerns
    Lightweight local development
    Remote build ownership
    Git-based synchronization
    Reproducibility
    Minimal template surface
    Explicit ownership of generated state

============================================================
17. DEFAULT DECISION RULE
============================================================

When faced with multiple implementation options, prefer the option that:

1. preserves local/remote separation
2. keeps the local environment lightweight
3. keeps generated build state remote
4. keeps source code local
5. uses Git as the synchronization boundary
6. avoids introducing unnecessary tooling
7. preserves the existing Jupyter/Colab remote architecture
8. minimizes duplication between local and remote responsibilities
9. keeps the project reproducible
10. requires the fewest architectural exceptions

Do not optimize for conformity with conventional Android Studio workflows.

Optimize for this project's architecture.

============================================================
18. FINAL RULE
============================================================

Before implementing anything Android-related, ask yourself:

    "Which side of the pipeline owns this responsibility?"

If the answer is unclear, do not silently assume it belongs locally.

Identify the ownership boundary first.

This project is intentionally designed around:

    LOCAL = EDIT

    GIT = SYNCHRONIZE

    REMOTE = BUILD

    APK = ARTIFACT

    ADB = TEST

Preserve that architecture unless the user explicitly instructs you
to change it.
