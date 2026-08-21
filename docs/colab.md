# Layered architecture:

Your project can be divided into four layers:

```text
┌──────────────────────────────────────────┐
│  1. PROJECT SOURCE(locally)              │
│                                          │
│  Kotlin                                  │
│  XML                                     │
│  Manifest                                │
│  resources                               │
│                                          │
│                    → Git                 │
└──────────────────────────────────────────┘

┌──────────────────────────────────────────┐
│  2. BUILD DEFINITION(remotely)           │
│                                          │
│  build.gradle                            │
│  settings.gradle                         │
│  gradle.properties                       │
│  Gradle wrapper                          │
│                                          │
│                    → Git                 │
└──────────────────────────────────────────┘

┌──────────────────────────────────────────┐
│  3. BUILD ENVIRONMENT(remotely)          │
│                                          │
│  JDK                                     │
│  Android SDK                             │
│  build-tools                             │
│  Gradle                                  │
│  Kotlin tooling                          │
│                                          │
│                    → Colab               │
└──────────────────────────────────────────┘

┌──────────────────────────────────────────┐
│  4. GENERATED OUTPUT(Google_drive)       │
│                                          │
│  app/build/                              │
│  APK                                     │
│  .class                                  │
│  .dex                                    │
│  intermediates                           │
│  generated resources                     │
│                                          │
│                    → Colab temporarily   │
└──────────────────────────────────────────┘
```

Then:

```text
APK
 │
 ▼
Kali
 │
 ▼
ADB
 │
 ▼
Android device
```

---

## 1. Example project:

```text
cam-service/
│
├── app/
│   ├── src/                         ← SOURCE
│   │   └── main/
│   │       ├── AndroidManifest.xml  ← SOURCE
│   │       ├── java/                ← SOURCE
│   │       │   └── com/termux/camera/
│   │       │       ├── analysis/
│   │       │       ├── service/
│   │       │       ├── shell/
│   │       │       ├── tiles/
│   │       │       └── ui/
│   │       └── res/                 ← SOURCE
│   │
│   ├── build.gradle                 ← SOURCE/BUILD CONFIG
│   └── build/                       ← GENERATED
│
├── gradle/
│   └── wrapper/                     ← BUILD TOOLING
│
├── build.gradle                     ← BUILD CONFIG
├── settings.gradle                  ← BUILD CONFIG
├── gradle.properties                ← BUILD CONFIG
├── gradlew                          ← BUILD TOOLING
├── gradlew.bat                      ← BUILD TOOLING
│
├── *.md                             ← DOCUMENTATION
│
└── generated build artifacts        ← NOT SOURCE
```

```text
app/build/
```

## It contains hundreds of generated files — `.dex`, `.class`, intermediates, merged resources, caches, etc.

# 3. Git classificatio:

## 🟢 A. Source artifacts:

These are **project source/configuration**.

So all of this belongs in Git:

```text
ExposureAnalyzer.kt
ObstructionDetector.kt

BurstScheduler.kt
CameraCommandReceiver.kt
CameraController.kt
CameraForegroundService.kt
CameraSettings.kt
VideoRecorder.kt

ScriptExecutor.kt
CameraTileService.kt
SettingsActivity.kt
```

Those are your actual application.

The same applies to:

```text
ic_qs_camera.xml
strings.xml
styles.xml
```

and:

```text
AndroidManifest.xml
```

---

## 🟢 B. Gradle files also belong in Git(But not locally):

These:

```text
build.gradle
app/build.gradle
settings.gradle
gradle.properties
```

They describe **how the application is built**.

Therefore:

```text
Git
 ├── build.gradle
 ├── app/build.gradle
 ├── settings.gradle
 └── gradle.properties
```

---

## 🟢 C. Gradle wrapper belongs in Git(Not needed locally):

Your project has:

```text
gradle/
└── wrapper/
    ├── gradle-wrapper.jar
    └── gradle-wrapper.properties

gradlew
gradlew.bat
```

This is exactly what you want.

The wrapper lets the project specify which Gradle distribution it needs rather than assuming the remote machine already has the correct Gradle installed.

So:

```text
Git: YES
```

for all of those.

This is one of the most important pieces of the remote-build design.

---

## 🔴 D. `app/build/` is the big NO

This is a **build artifact**.

It is the result of:

```text
SOURCE
   +
BUILD CONFIG
   +
DEPENDENCIES
   +
ANDROID SDK
   +
GRADLE
   ↓
APK
```

Therefore:

```text
Git ──────── source
             ↓
          Colab build
             ↓
        app-debug.apk
```

not:

```text
Git
 └── app-debug.apk
```

---

# 4. What happens locally:

```text
cam-service/
│
├── source
├── Gradle configuration
├── documentation
├── Git
└── development tools
```

You edit:

```text
CameraController.kt
CameraForegroundService.kt
SettingsActivity.kt
...
```

Then:

```bash
git status
git add .
git commit
git push
```

---

# 5. What happens in Colab:

Takes Git repository and creates the **build environment** around it.

Conceptually:

```text
                    Git repository
                         │
                         ▼
                 ┌───────────────┐
                 │     Colab     │
                 │               │
                 │ clone project │
                 │               │
                 │ install JDK   │
                 │ install SDK   │
                 │               │
                 │ ./gradlew     │
                 │ assembleDebug │
                 └───────┬───────┘
                         │
                         ▼
                    app-debug.apk
```

---

# 6. Mapping files in project:

| Item                    | Git? | Kali | Colab |
| ----------------------- | ---: | ---: | ----: | ------------------------------------ |
| `app/src/main/java/...` |   ✅ | Edit | Build |
| `app/src/main/res/...`  |   ✅ | Edit | Build |
| `AndroidManifest.xml`   |   ✅ | Edit | Build | 13. So let's map your actual project |

Here's how I'd classify **your current `cam-service` project**:
| `app/build.gradle` | ✅ | Edit | Read/build |
| `build.gradle` | ✅ | Edit | Read/build |
| `settings.gradle` | ✅ | Edit | Read/build |
| `gradle.properties` | ✅ | Edit | Read/build |
| `gradlew` | ✅ | Use | Use |
| `gradlew.bat` | ✅ | Keep | Usually irrelevant |
| `gradle/wrapper/*` | ✅ | Use | Use |
| README/docs | ✅ | Read/edit | Usually irrelevant |
| `app/build/` | ❌ | Delete/ignore | Generate |
| `.class` | ❌ | No | Generate |
| `.dex` | ❌ | No | Generate |
| `intermediates/` | ❌ | No | Generate |
| `app-debug.apk` | ❌\* | Receive | Generate |
| Android SDK | ❌ | Not required for build | Install |
| JDK | ❌ | Optional | Required |
| Gradle installation | ❌ | Not required | Wrapper handles it |

---

# 7. `.gitignore`:

```gitignore
# Gradle
.gradle/

# Android build output
build/
*/build/

# Local Android SDK configuration
local.properties

# IDE
.idea/
*.iml

# OS
.DS_Store

# Generated APKs
*.apk
*.aab

# Kotlin
.kotlin/

# Temporary files
*.log
```

---

# 8. Deployment map:

Something like:

```text
                    CAM-SERVICE
                         │
        ┌────────────────┼─────────────────┐
        │                │                 │
        ▼                ▼                 ▼
      GIT              KALI             COLAB
        │                │                 │
   ┌────┴────┐      ┌────┴────┐       ┌────┴─────┐
   │         │      │         │       │          │
 source   config   editor     ADB    JDK        SDK
 docs     wrapper             │      Gradle     deps
                              │       │
                              ▼       ▼
                           Android   APK
                           device
```

```
######
######
######
######
######
```

---

# 3. Environment & Tooling Baseline

## 3.1 Components Installed by Setup Stage

| Component                  | Default Configuration                                           |
| -------------------------- | --------------------------------------------------------------- |
| Java                       | OpenJDK 17                                                      |
| Android command-line tools | Google command-line tools, version `15859902`                   |
| Android SDK platform       | API 33                                                          |
| Android Build Tools        | 33.0.2                                                          |
| Android platform-tools     | Includes ADB                                                    |
| Gradle                     | 8.4                                                             |
| Kotlin compiler            | 1.9.0                                                           |
| Git                        | Installed through `apt`                                         |
| Supporting tools           | `curl`, `unzip`, `zip`, `wget`, `ca-certificates`, `file`, `jq` |

These are baseline environment versions. The project's Gradle configuration remains the final authority for project build compatibility.

---

# 4. Development & Operational Workflow

## Typical Development Iteration

```text
                    LOCAL KALI
                         │
                    edit source
                         │
                         ▼
                    git commit
                         │
                         ▼
                    git push
                         │
                         ▼
                      GITHUB
                         │
             ┌───────────┴───────────┐
             │                       │
             ▼                       ▼
   tooling repository       Android repository
             │                       │
             └───────────┬───────────┘
                         ▼
                 MasterBuild.ipynb
                         │
                         ▼
                       COLAB
                         │
                 ┌───────┴───────┐
                 ▼               ▼
               setup            sync
                 │               │
                 └───────┬───────┘
                         ▼
                       build
                         │
                         ▼
                        APK
                         │
                         ▼
                    LOCAL KALI
                         │
                         ▼
                        ADB
                         │
                         ▼
                  Physical device

```

### 1. Fresh Colab Runtime Session

When starting a brand new Colab runtime:

```text
MasterBuild.ipynb
        ↓
setup-android-colab
        ↓
sync-project
        ↓
android-build

```

### 2. Active Runtime (Subsequent Code Pushes)

When making further code changes during an active runtime:

```text
MasterBuild.ipynb
        ↓
sync-project
        ↓
android-build

```

(The setup stage is skipped since tools are already provisioned).

---

# 5. Security & Boundary Considerations

- **Secrets Management:** Avoid embedding passwords, keystores, or raw GitHub personal access tokens directly inside `MasterBuild.ipynb` or committed scripts. Use environment variables or Colab's `userdata` secrets engine.

- **Git Boundary:** Commit only source code, project Gradle configurations, and wrapper files. Never commit build directories (`/build`, `.gradle`), generated APKs, or Colab environment config files (`~/.android-colab-env`).

# Gradle(Non-locall approach):

## Workarounds to Achieve Custom Defaults

To automate the creation of projects with your specific default values, you must use one of the following approaches:

### Post-Generation Scripting (Simplest for Individuals)

For individual use, the most common practice is to wrap the `gradle init` command in a shell script (Bash/PowerShell) that:

1.  Runs `gradle init ...` with standard flags.
2.  Immediately uses `sed`, `awk`, or string replacement to inject your specific values into the generated files.

**Example Shell Script Logic:**

```bash
# 1. Generate standard project
gradle init --type java-library --dsl kotlin --project-name MyApp

# 2. Inject custom values into gradle.properties
echo "org.gradle.jvmargs=-Xmx2048m" >> gradle.properties
echo "android.compileSdkVersion=34" >> gradle.properties

# 3. Update gradle-wrapper.properties directly
sed -i 's/distributionUrl=.*/distributionUrl=https\://services.gradle.org/distributions/gradle-8.9-bin.zip/' gradle/wrapper/gradle-wrapper.properties
```

### Summary of File Customization

| File                            | Native `gradle init` Support       | How to Customize Defaults                                                                                                                       |
| :------------------------------ | :--------------------------------- | :---------------------------------------------------------------------------------------------------------------------------------------------- |
| **`settings.gradle`**           | **Partial** (`--project-name`)     | Use `--project-name` flag or edit post-generation.                                                                                              |
| **`build.gradle`**              | **Partial** (`--java-version`)     | Use `--java-version`. For `compileSdkVersion`, you **must** use a custom plugin or post-generation script.                                      |
| **`gradle.properties`**         | **None**                           | Must be appended via script or generated by a custom plugin.                                                                                    |
| **`gradle-wrapper.properties`** | **None** (Uses CLI Gradle version) | The wrapper version matches the Gradle version used to run `init`. To force a different version, you must edit the file or use a custom plugin. |
