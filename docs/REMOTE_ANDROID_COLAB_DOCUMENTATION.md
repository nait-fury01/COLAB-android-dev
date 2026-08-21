# Remote Android Development on Google Colab
## Three-Notebook Architecture Documentation

This document describes the three Colab notebooks that implement the remote Android development workflow:

1. `setup-android-colab.ipynb`
2. `sync-project.ipynb`
3. `android-build.ipynb`
4. `MasterBuild.ipynb`: orchestration layer** that unifies execution in Colab.

They are the notebook equivalents of the three Bash responsibilities previously defined as:

- environment setup
- Git/project synchronization
- Gradle/build/test operations

The architecture deliberately separates these responsibilities so that the **Colab runtime**, **project source code**, and **build operations** are independent concerns.

The MasterBuild notebook adds an **orchestration layer**: verifies the three shell scripts, runs setup, reloads the setup environment, synchronizes the Android project, and then runs the build stage.

---

# 1. MasterBuild & GitHub–Colab Architecture

The overall workflow is:
```text
          
                LOCAL DEVELOPMENT MACHINE
                (Kali / editor / Git / ADB)
                            |
                            | git push
                            v
                        +-------+
                        | GitHub|
                        +-------+
                            |
          +-----------------+-----------------+
          |                                   |
          v                                   v
      Remote-Android-Dev                    Android Project   tooling repository                     repository
          |                                   |
          | scripts                           | source/config
          |                                   |
          +-----------------+-----------------+
                            |
                            | clone/pull
                            v
                    GOOGLE COLAB RUNTIME
                            |
                            v
                    MasterBuild.ipynb
                  (single Colab entry point)
                            |
          +-----------------+-----------------+
          |                 |                 |
          v                 v                 v
   setup-android-        sync-project.sh   android-build.sh
   colab.sh                 |                 |
          |                 |                 |
          v                 v                 v
    JDK / Android       Android project    ./gradlew
    SDK / Build Tools   checkout/source    tests/lint/build
   Kotlin/tooling           |                 |
          |                 |                 |
          +-----------------+-----------------+
                            |
                            v
                        APK artifact
                            |
                            | download
                            v
                    LOCAL DEVELOPMENT MACHINE
                            |
                            v
                          ADB
                            |
                            v
                      Android device              
```

```text
              MasterBuild.ipynb
              (ORCHESTRATION ONLY)
                      |
        +-------------+-------------+
        |             |             |
        v             v             v
    setup.sh      sync.sh       build.sh
        |             |             |
        v             v             v
    Environment    Project       ./gradlew
    provisioning   checkout      execution
        |             |             |
        +-------------+-------------+
                      |
                      v
                     APK


setup-android-colab.sh
          │
          ├── installs environment
          │
          └── ~/.android-colab-env
                     │
                     ▼
                MasterBuild
                     │
             environment available
                     │
             ┌───────┴───────┐
             ▼               ▼
           sync            build

```

---

## What MasterBuild Actually Does

The Master notebook performs the following lifecycle:

```text
1. Configure repositories
        ↓
2. Verify Git
        ↓
3. Clone/update Remote-Android-Dev
        ↓
4. Locate scripts/
        ↓
5. Execute setup-android-colab.sh
        ↓
6. Reload environment variables
        ↓
7. Execute sync-project.sh
        ↓
8. Execute android-build.sh
        ↓
9. Inspect build artifacts

```

The environment reload step is critical.

Because the setup script executes as a child shell process, an `export` performed inside it cannot automatically modify the parent Colab Python kernel. `MasterBuild.ipynb` therefore reloads `~/.android-colab-env` after setup before launching the subsequent stages.

---

## GitHub ↔ Colab: The Important Relationship

GitHub stores what the system is. Colab temporarily provides somewhere to run it

### GitHub is persistent

GitHub contains the assets that must survive a Colab session:

```text
Remote-Android-Dev
├── scripts/
├── colab/
├── docs/
└── templates/...

Android project repository
├── app/
├── src/
├── res/
├── gradle/
├── gradlew
├── build.gradle.kts
├── settings.gradle.kts
└── ...

```

### Colab is disposable

Colab contains the runtime state necessary to perform the work:

```text
/content/
├── remote-android-dev/
│   └── scripts/
│
├── android-project/
│   └── Android project checkout
│
├── Android SDK
├── JDK
├── Gradle/Kotlin tooling
├── dependency caches
└── generated build artifacts

```

## Two Git Repositories: Two Different Purposes

### 1. Remote-Android-Dev Repository

Infrastructure/tooling repository**. It contains:

* `scripts/`
* `colab/`
* `docs/`
* `templates/`

`MasterBuild.ipynb` retrieves this repository first. Its purpose is:

> **How do we operate the remote Android development environment?**

### 2. Android Application Repository

Contains the application source code:

* Kotlin / Java source
* XML resources
* `AndroidManifest.xml`
* Gradle configuration & Gradle Wrapper

`sync-project.sh` retrieves this repository. Its purpose is:

> **What Android application are we building?**

This separation allows the same remote tooling repository to build multiple Android projects independently:

```text
                Remote-Android-Dev
                         │
             ┌───────────┼───────────┐
             ▼           ▼           ▼
           App A       App B       App C
             │           │           │
             ▼           ▼           ▼
           Colab       Colab       Colab

```

---

## The Complete Responsibility Boundary

| Layer | Source of truth | Responsibility |
| --- | --- | --- |
| **Tooling** | `Remote-Android-Dev` GitHub repo | Defines remote environment/pipeline |
| **Application** | Android project GitHub repo | Defines Android application |
| **MasterBuild** | GitHub tooling repo / Colab | Orchestrates execution |
| **Colab runtime** | Temporary | Provides compute/environment |
| **Gradle Wrapper** | Android project repo | Defines project's Gradle version

 |
| **APK / Build output** | Colab | Generated artifact |
| **Device** | Local Kali + Android device | Runtime testing |

> **Principle:** Colab should never become the authoritative location for source code or tooling. Any manual change in Colab intended to survive future sessions must be converted into a reproducible commit in the appropriate Git repository.

---


# 2. Design Principles

## 2.1 Colab is the build machine, not the source of truth

The source of truth is the Git repository.

Colab should normally contain:

- a temporary checkout of the repository
- downloaded dependencies
- Android SDK components
- Gradle caches
- generated build output
- test/lint output
- generated APKs

The source repository should contain the project source and configuration, not Colab's generated state.

---

## 2.2 The Android project owns its Gradle Wrapper

A critical distinction is:

```text
System/bootstrap Gradle
        vs.
Project Gradle Wrapper
```

`setup-android-colab.ipynb` installs Gradle 8.4 as part of the remote environment.

However, the actual Android project is expected to contain:

```text
gradlew
gradlew.bat
gradle/
    wrapper/
        gradle-wrapper.jar
        gradle-wrapper.properties
```

The build notebook uses:

```bash
./gradlew
```

rather than:

```bash
gradle
```

This means the project's wrapper controls the Gradle version used to build that project.

The system Gradle installation is therefore primarily a bootstrap/administrative tool and is not the authority for the project's normal Android build.

---

# 3. Notebook 1 — `setup-android-colab.ipynb`

## Purpose

`setup-android-colab.ipynb` creates the **Android development/build environment inside a Colab runtime**.

It is analogous to preparing a fresh Linux workstation before opening an Android project.

It does not clone the project and does not build an APK.

---

## 3.1 What it installs

The current notebook installs/configures:

| Component | Current configuration |
|---|---|
| Java | OpenJDK 17 |
| Android command-line tools | Google command-line tools, version identifier `15859902` |
| Android SDK platform | API 33 |
| Android Build Tools | 33.0.2 |
| Android platform-tools | Includes ADB |
| Gradle | 8.4 |
| Kotlin compiler | 1.9.0 |
| Git | Installed through apt |
| Supporting tools | curl, unzip, zip, wget, ca-certificates, file, jq |

These versions are explicitly configured near the beginning of the notebook.

They are **environment versions**, not necessarily the final versions required by every Android project.

The project's Gradle configuration remains the authority for project-specific compatibility.

---

# 4. Environment Variables

The setup notebook establishes:

```text
JAVA_HOME
ANDROID_HOME
ANDROID_SDK_ROOT
GRADLE_HOME
KOTLIN_HOME
PATH
```

The relevant paths are approximately:

```text
~/android-sdk
~/.android-colab/gradle-8.4
~/.android-colab/kotlin-1.9.0
```

The actual Java path is detected from the installed `java` executable rather than hard-coded.

---

# 5. Android SDK Setup

The notebook installs Google's Android command-line tools and exposes:

```text
sdkmanager
```

It then uses `sdkmanager` to install:

```text
platform-tools
platforms;android-33
build-tools;33.0.2
```

The command-line tools approach is intentional.

Android Studio is **not required** for this architecture.

The resulting SDK provides tools needed by Gradle and Android builds, including ADB and Android packaging/build tooling.

---

# 6. Gradle Setup

The notebook downloads:

```text
Gradle 8.4
```

and installs it under:

```text
~/.android-colab/gradle-8.4
```

It exposes:

```bash
gradle
```

through `PATH`.

Again, this should not be confused with the project wrapper.

Normal project builds should be:

```bash
./gradlew assembleDebug
```

not:

```bash
gradle assembleDebug
```

---

# 7. Kotlin Setup

The notebook installs the standalone Kotlin compiler:

```text
Kotlin 1.9.0
```

and exposes:

```bash
kotlinc
```

through `PATH`.

This is useful as part of the requested remote development environment.

However, normal Android application Kotlin compilation should still happen through the project's Gradle build.

For example:

```bash
./gradlew assembleDebug
```

rather than manually compiling Android application Kotlin files with `kotlinc`.

---

# 8. Environment Persistence

The setup notebook writes:

```text
~/.android-colab-env
```

containing exports for the major environment variables.

Conceptually:

```bash
source ~/.android-colab-env
```

restores those shell variables in a shell.

This file is an environment convenience file. It is not a project file and should not be committed to the Android repository.

---

# 9. Verification

The final cells verify:

```bash
java -version
gradle --version
kotlinc -version
adb version
sdkmanager --version
```

and list installed Android SDK packages.

This gives the first useful checkpoint:

> Is the Colab machine ready to build an Android project?

If this notebook fails, there is no reason to debug the Android project's Kotlin/XML code yet.

---

# 10. Notebook 2 — `sync-project.ipynb`

## Purpose

`sync-project.ipynb` manages the **Android project's source code inside Colab**.

Its job is deliberately narrower than environment setup.

It does:

```text
Git clone
Git update
branch selection
repository verification
Android project verification
```

It does not build the APK.

---

# 11. Configuration

The notebook requires:

```python
REPO_URL = "..."
```

and optionally:

```python
BRANCH = "main"
```

The default project directory is:

```text
./android-project
```

unless:

```text
ANDROID_PROJECT_DIR
```

has been set.

Therefore the expected Colab workspace becomes:

```text
android-project/
```

---

# 12. First Run

If the directory does not contain a Git repository, the notebook clones the repository.

With a branch specified:

```bash
git clone --branch <branch> --single-branch <repository> android-project
```

Without a branch, it clones the repository normally.

The notebook therefore obtains **everything tracked by Git**, not just Kotlin files.

That includes, for example:

```text
app/src/main/java/.../*.kt
app/src/main/res/layout/*.xml
AndroidManifest.xml
build.gradle
build.gradle.kts
settings.gradle
gradle.properties
gradle/wrapper/*
gradlew
```

depending on what actually exists in the repository.

---

# 13. Subsequent Runs

If `android-project/.git` already exists, the notebook treats the directory as an existing checkout.

It verifies that:

```text
origin
```

matches the requested repository URL.

It then fetches the selected branch and performs:

```bash
git merge --ff-only origin/<branch>
```

This is intentional.

The Colab workspace is treated as a **consumer of repository changes**, not as a place to perform source-code merges.

---

# 14. Why Fast-Forward Only?

Suppose the remote repository contains:

```text
A -- B -- C
```

and Colab has:

```text
A -- B
```

A fast-forward update is safe:

```text
A -- B -- C
```

But if Colab somehow contains its own independent commit:

```text
A -- B -- C        remote
     \
      D            Colab
```

a normal `git pull` could initiate a merge.

This architecture deliberately refuses to silently perform that merge.

That prevents Colab from becoming an accidental source-control development environment.

The correct response is to resolve the Git situation deliberately in the source-control environment.

---

# 15. Android Project Verification

After synchronization, the notebook checks for:

```text
./gradlew
```

It also warns if it cannot find:

```text
settings.gradle
```

or:

```text
settings.gradle.kts
```

and warns if:

```text
./app
```

does not exist.

The important check is `gradlew`.

Without the project wrapper, the build notebook cannot reliably use the project's declared Gradle version.

---

# 16. Notebook 3 — `android-build.ipynb`

## Purpose

`android-build.ipynb` is the **build/test interface**.

It operates on the project produced by `sync-project.ipynb`.

Its central command is:

```bash
./gradlew
```

Everything else is a convenient notebook representation of Gradle tasks.

---

# 17. Dependency Relationship

The build notebook expects:

```text
PROJECT_DIR/
    gradlew
```

Therefore:

```text
setup
   ↓
sync
   ↓
build
```

is the normal sequence.

Trying to run the build notebook before synchronizing a project should fail with a project-not-found or missing-`gradlew` error.

---

# 18. Environment Verification

Before building, the notebook checks:

```bash
java -version
./gradlew --version
adb version
```

The particularly important check is:

```bash
./gradlew --version
```

because it verifies the actual Gradle Wrapper associated with the project.

This is more meaningful for the Android build than simply checking:

```bash
gradle --version
```

---

# 19. Debug Build

The standard development build is:

```bash
./gradlew assembleDebug
```

The notebook runs exactly that command.

The expected artifact for a conventional Android `app` module is:

```text
app/build/outputs/apk/debug/app-debug.apk
```

The notebook then checks for that file and reports its location and size.

---

# 20. Tests

The notebook exposes:

```bash
./gradlew test
```

This runs the project's JVM unit-test tasks covered by the Gradle `test` lifecycle.

It does not automatically mean that every Android/instrumentation test has run.

If the project later requires instrumentation tests, a specific task such as:

```bash
./gradlew connectedDebugAndroidTest
```

may be appropriate, assuming a suitable Android device/emulator is available.

The notebook deliberately provides an arbitrary Gradle-command cell for tasks not explicitly represented by its standard cells.

---

# 21. Lint

The notebook provides:

```bash
./gradlew lint
```

This invokes the Android project's lint configuration through Gradle.

Lint is useful for catching:

- Android API misuse
- resource problems
- manifest issues
- common Android correctness problems
- some Kotlin/Java-related issues
- project-specific lint violations

The exact checks depend on the project's Android Gradle Plugin and lint configuration.

---

# 22. Gradle Check

The notebook provides:

```bash
./gradlew check
```

`check` is a lifecycle task.

Exactly which tasks participate depends on the project's Gradle plugins and configuration.

It should therefore be viewed as:

> Run the project's configured verification lifecycle.

not as a guarantee that every conceivable test has run.

---

# 23. Clean

The notebook provides:

```bash
./gradlew clean
```

This removes generated Gradle build output.

It is useful when diagnosing problems involving stale generated artifacts.

It does not delete the Git repository's tracked source files.

---

# 24. Gradle Task Inspection

The notebook provides:

```bash
./gradlew tasks
```

This is especially useful when developing the build workflow because Android/Gradle projects can have many generated tasks.

Instead of adding a wrapper cell for every possible Gradle task, the notebook provides an arbitrary-command cell.

For example:

```bash
./gradlew :app:testDebugUnitTest --stacktrace
```

or:

```bash
./gradlew :app:assembleDebug --stacktrace
```

---

# 25. Dependency Inspection

The notebook provides:

```bash
./gradlew dependencies
```

This is useful when investigating dependency resolution and dependency conflicts.

For a multi-module project, more targeted Gradle commands may be preferable, for example:

```bash
./gradlew :app:dependencies
```

The notebook's arbitrary-command mechanism allows this without modifying the notebook structure.

---

# 26. Relationship Between Source Files and the Three Notebooks

The important separation is:

```text
Git repository
│
├── Kotlin source
├── XML resources
├── Manifest
├── Gradle build files
├── settings.gradle(.kts)
├── gradle.properties
├── gradle/wrapper/
├── gradlew
└── other tracked project files
```

These belong to the **project**.

They are synchronized by:

```text
sync-project.ipynb
```

The following do **not** belong in Git merely because they appear in Colab:

```text
app/build/
.gradle/
Gradle caches
generated APKs
compiled classes
DEX output
temporary downloads
~/.android-colab/
~/.android-colab-env
```

These are environment/build artifacts.

---

# 27. What Happens During a Typical Development Iteration

Assume the developer edits:

```text
MainActivity.kt
```

on the local development machine.

The workflow is:

```text
1. Edit source locally
        |
        v
2. Git commit
        |
        v
3. Git push
        |
        v
4. Open/reconnect Colab
        |
        v
5. Run setup notebook if the runtime needs provisioning
        |
        v
6. Run sync notebook
        |
        v
7. Run build notebook
        |
        v
8. ./gradlew assembleDebug
        |
        v
9. app-debug.apk
        |
        v
10. Transfer APK to local machine
        |
        v
11. adb install / adb install -r
        |
        v
12. Test on physical device
```

When another source change is made:

```text
local edit
   ↓
git commit
   ↓
git push
   ↓
sync-project.ipynb
   ↓
android-build.ipynb
```

The environment setup normally does **not** need to be repeated unless the Colab runtime has been reset or the environment itself needs to change.

---

# 28. Colab Runtime Persistence

This distinction is particularly important with Colab.

A Colab runtime is not equivalent to a permanent server.

The runtime can disappear.

Therefore:

```text
Git repository
        = persistent project state

Colab runtime
        = disposable build environment
```

The setup notebook exists precisely because the runtime may need to be recreated.

A fresh runtime generally means:

```text
Run setup notebook
        ↓
Run sync notebook
        ↓
Run build notebook
```

A still-active runtime normally only needs:

```text
sync notebook
        ↓
build notebook
```

after source changes.

---

# 29. Failure-Diagnosis Model

One of the biggest advantages of separating the notebooks is that errors can be classified.

## Environment failure

Examples:

```text
java: command not found
sdkmanager: command not found
adb: command not found
Gradle cannot start
Android SDK not found
```

Investigate:

```text
setup-android-colab.ipynb
```

---

## Repository failure

Examples:

```text
Git authentication failure
repository does not exist
branch does not exist
fast-forward failed
gradlew missing
wrong repository
```

Investigate:

```text
sync-project.ipynb
```

---

## Android/Gradle project failure

Examples:

```text
Kotlin compilation error
resource linking failed
AAPT2 error
manifest merger error
dependency resolution failure
Gradle task failure
unit test failure
lint failure
```

Investigate:

```text
android-build.ipynb
```

and, more importantly, the project's:

```text
build.gradle(.kts)
settings.gradle(.kts)
gradle.properties
gradle/libs.versions.toml
app/build.gradle(.kts)
Kotlin/XML/source files
```

---

# 30. The Error Boundary

A useful mental model is:

```text
                  ERROR
                    |
          +---------+---------+
          |         |         |
          v         v         v
      Environment   Git     Project/Build
          |         |         |
          v         v         v
       setup      sync      build
```

This prevents a common mistake:

> Do not debug Kotlin code when the SDK is broken.

Likewise:

> Do not reinstall Android SDK components because Git failed to pull the project.

And:

> Do not change Gradle versions randomly because a repository URL is wrong.

The notebooks create boundaries that make diagnosis easier.

---

# 31. What Each Notebook Owns

| Responsibility | Setup | Sync | Build |
|---|:---:|:---:|:---:|
| Install Java | ✓ | | |
| Install Android SDK | ✓ | | |
| Install Build Tools | ✓ | | |
| Install ADB | ✓ | | |
| Install system Gradle | ✓ | | |
| Install Kotlin compiler | ✓ | | |
| Install Git | ✓ | | |
| Clone repository | | ✓ | |
| Pull/update repository | | ✓ | |
| Select Git branch | | ✓ | |
| Verify `gradlew` | | ✓ | ✓ |
| Build APK | | | ✓ |
| Run tests | | | ✓ |
| Run lint | | | ✓ |
| Run Gradle checks | | | ✓ |
| Clean build output | | | ✓ |
| Inspect Gradle tasks | | | ✓ |
| Inspect dependencies | | | ✓ |

---

# 32. What Should Not Be Combined

The three notebooks should remain separate.

Combining everything into one giant notebook would make it harder to:

- diagnose failures
- rerun only the required stage
- understand responsibility
- change build commands independently
- reuse the environment for another project

The separation also mirrors the conceptual layers:

```text
Machine
   ↓
Project
   ↓
Build
```

which correspond to:

```text
setup
   ↓
sync
   ↓
build
```

---

# 33. What Could Eventually Be Combined

The synchronization and build notebooks are more closely related than the setup notebook.

A future "developer workflow" notebook could optionally orchestrate:

```text
sync
  ↓
verify
  ↓
build
  ↓
test
  ↓
artifact collection
```

However, that should be an **orchestration layer**, not a replacement for the three underlying responsibilities.

For example:

```text
android-dev.ipynb
      |
      +--> sync-project.ipynb logic
      |
      +--> android-build.ipynb logic
```

The individual notebooks should remain independently usable.

---

# 34. Project-Specific vs Environment-Specific Configuration

This distinction is fundamental.

## Environment-specific

Handled by:

```text
setup-android-colab.ipynb
```

Examples:

```text
JDK installation
Android SDK installation
ADB
system Gradle
standalone Kotlin compiler
PATH
ANDROID_SDK_ROOT
JAVA_HOME
```

## Project-specific

Handled by Git and the project itself:

```text
Gradle Wrapper version
Android Gradle Plugin
Kotlin Gradle Plugin
compileSdk
targetSdk
minSdk
dependencies
build variants
signing configuration
modules
source code
resources
tests
```

The project should therefore not depend on the Colab notebook remembering arbitrary project configuration.

---

# 35. Why `gradlew` Is So Important

The repository should contain the Gradle Wrapper.

The synchronization notebook verifies it.

The build notebook invokes it.

Therefore the chain is:

```text
Git
 |
 +-- gradlew
 |
 +-- gradle/wrapper/gradle-wrapper.jar
 |
 +-- gradle/wrapper/gradle-wrapper.properties
 |
 v
android-build.ipynb
 |
 v
./gradlew
 |
 v
correct Gradle version for the project
```

This greatly reduces "works on one machine but not another" problems caused by different system Gradle installations.

---

# 36. Git Boundary

A recommended repository boundary is:

```text
COMMIT
│
├── app/src/
├── build.gradle(.kts)
├── settings.gradle(.kts)
├── gradle.properties
├── gradle/
│   └── wrapper/
├── gradlew
├── gradlew.bat
└── other intentional project configuration
```

Not:

```text
DO NOT COMMIT
│
├── app/build/
├── .gradle/
├── generated/
├── APKs
├── compiled classes
├── DEX output
├── Colab environment files
└── downloaded SDK/Gradle/Kotlin distributions
```

A proper `.gitignore` should enforce this boundary.

---

# 37. Security Considerations

The notebooks should be treated as build infrastructure.

Do not put secrets directly into:

```text
REPO_URL
```

if the URL contains credentials.

Avoid embedding:

```text
GitHub tokens
passwords
keystore passwords
API keys
signing credentials
```

in notebook cells.

Colab notebooks can be saved, shared, copied, or exposed accidentally.

For private repositories, authentication should eventually be handled through a deliberate credential mechanism rather than hard-coded credentials.

---

# 38. Current Limitations

The three notebooks currently establish the architecture, but several areas should be validated against the actual Android project before treating the system as production-ready.

## 38.1 Toolchain compatibility

The setup notebook currently pins:

```text
JDK 17
API 33
Build Tools 33.0.2
Gradle 8.4
Kotlin 1.9.0
```

The actual project's:

```text
Android Gradle Plugin
Kotlin plugin
Gradle Wrapper
compileSdk
buildToolsVersion, if explicitly specified
```

must be checked for compatibility.

The project wrapper can request a different Gradle version than the bootstrap Gradle installed by the setup notebook.

That is not inherently a problem.

---

## 38.2 Android instrumentation testing

`./gradlew test` is not the same thing as running tests on an Android device.

Device/emulator tests may require:

```bash
./gradlew connectedDebugAndroidTest
```

and an available Android device/emulator.

The current notebooks do not automatically create or manage a Colab Android emulator.

---

## 38.3 APK signing

A debug APK is straightforward.

Release builds can require:

```text
keystore
signing configuration
credentials
secure secret handling
```

Those should be designed separately rather than putting credentials into these notebooks.

---

## 38.4 Artifact transfer

The build notebook identifies:

```text
app/build/outputs/
```

but artifact transfer back to the local Kali machine is a separate concern.

That should eventually become its own small workflow rather than mixing device deployment into the build logic.

---

# 39. Recommended Operational Workflow

For a normal development session:

### Fresh Colab runtime

```text
setup-android-colab.ipynb
        ↓
sync-project.ipynb
        ↓
android-build.ipynb
```

### Existing runtime, new source changes

```text
sync-project.ipynb
        ↓
android-build.ipynb
```

### Debugging a build problem

Run:

```text
android-build.ipynb
```

and use:

```bash
./gradlew <task> --stacktrace
```

### Environment problem

Return to:

```text
setup-android-colab.ipynb
```

### Repository problem

Return to:

```text
sync-project.ipynb
```

---

# 40. Final Architecture

The three notebooks form a small remote Android build system:

```text
                         GIT
                          |
                          | source/configuration
                          v
                +---------------------+
                | sync-project.ipynb  |
                +----------+----------+
                           |
                           v
                  Android project
                           |
                           |
          +----------------+----------------+
          |                                 |
          v                                 v
     project gradle                   source/resources
       wrapper                            Kotlin/XML
          |                                 |
          +----------------+----------------+
                           |
                           v
                android-build.ipynb
                           |
                           v
                       ./gradlew
                           |
          +----------------+----------------+
          |                |                |
          v                v                v
       compile            test            lint
          |
          v
         APK
          |
          v
       local Kali
          |
          v
         ADB
          |
          v
    physical Android device


The environment supporting everything above:

                setup-android-colab.ipynb
                           |
          +----------------+----------------+
          |                |                |
          v                v                v
        JDK             Android SDK       Gradle
                                           |
                                           v
                                    project ./gradlew
```

The fundamental rule is:

> **Setup prepares the machine. Sync obtains the project. Build operates on the project. Git remains the source of truth.**

That separation is the core of the architecture and is what makes the remote-development approach manageable.
