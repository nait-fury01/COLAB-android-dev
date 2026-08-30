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







# Setup-android-colab.sh:

/content# ls
android-build.sh   sample_data             sync-project.sh
/content# chmod +x *.sh
/content# ./setup-android-colab.sh 

============================================================
 Android CLI Development Environment - Google Colab
============================================================
Android SDK : /root/android-sdk
Java        : OpenJDK 17
Gradle      : 8.4
Kotlin      : 1.9.0
API         : android-33
Build tools : 33.0.2
============================================================

[INFO] Updating apt package index...
Get:1 https://cloud.r-project.org/bin/linux/ubuntu jammy-cran40/ InRelease [3,632 B]
Get:2 https://cli.github.com/packages stable InRelease [4,685 B]           
Get:3 http://security.ubuntu.com/ubuntu jammy-security InRelease [129 kB]  
Get:4 https://cli.github.com/packages stable/main amd64 Packages [355 B]   
Hit:5 http://archive.ubuntu.com/ubuntu jammy InRelease                     
Get:6 http://archive.ubuntu.com/ubuntu jammy-updates InRelease [128 kB]    
Get:7 https://r2u.stat.illinois.edu/ubuntu jammy InRelease [6,555 B]       
Get:8 https://r2u.stat.illinois.edu/ubuntu jammy/main all Packages [10.8 MB]
Get:9 http://security.ubuntu.com/ubuntu jammy-security/restricted amd64 Packages [7,634 kB]
Get:10 http://security.ubuntu.com/ubuntu jammy-security/main amd64 Packages [4,238 kB]
Get:11 http://security.ubuntu.com/ubuntu jammy-security/universe amd64 Packages [1,315 kB]
Hit:12 https://ppa.launchpadcontent.net/deadsnakes/ppa/ubuntu jammy InRelease
Get:13 http://archive.ubuntu.com/ubuntu jammy-backports InRelease [127 kB] 
Hit:14 https://ppa.launchpadcontent.net/ubuntugis/ppa/ubuntu jammy InRelease
Get:15 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 Packages [4,584 kB]
Get:16 http://archive.ubuntu.com/ubuntu jammy-updates/restricted amd64 Packages [7,948 kB]
Get:17 http://archive.ubuntu.com/ubuntu jammy-updates/universe amd64 Packages [1,619 kB]
Get:18 https://r2u.stat.illinois.edu/ubuntu jammy/main amd64 Packages [3,172 kB]
Fetched 41.7 MB in 4s (11.6 MB/s)                       
Reading package lists... Done
W: Skipping acquire of configured file 'main/source/Sources' as repository 'https://r2u.stat.illinois.edu/ubuntu jammy InRelease' does not seem to provide it (sources.list entry misspelt?)
[INFO] Installing base packages and JDK 17...
Reading package lists... Done
Building dependency tree... Done
Reading state information... Done
zip is already the newest version (3.0-12build2).
ca-certificates is already the newest version (20260601~22.04.1).
curl is already the newest version (7.81.0-1ubuntu1.26).
file is already the newest version (1:5.41-3ubuntu0.1).
git is already the newest version (1:2.34.1-1ubuntu1.17).
jq is already the newest version (1.6-2.1ubuntu3.2).
unzip is already the newest version (6.0-26ubuntu3.2).
The following additional packages will be installed:
  at-spi2-core fonts-dejavu-core fonts-dejavu-extra
  gsettings-desktop-schemas libatk-bridge2.0-0 libatk-wrapper-java
  libatk-wrapper-java-jni libatk1.0-0 libatk1.0-data libatspi2.0-0
  libgail-common libgail18 libgtk2.0-0 libgtk2.0-bin libgtk2.0-common
  librsvg2-common libxcomposite1 libxt-dev libxtst6 libxxf86dga1
  openjdk-17-jdk-headless openjdk-17-jre openjdk-17-jre-headless
  session-migration x11-utils
Suggested packages:
  gvfs libxt-doc openjdk-17-demo openjdk-17-source visualvm libnss-mdns
  fonts-ipafont-gothic fonts-ipafont-mincho fonts-wqy-microhei
  | fonts-wqy-zenhei fonts-indic mesa-utils
The following NEW packages will be installed:
  at-spi2-core fonts-dejavu-core fonts-dejavu-extra
  gsettings-desktop-schemas libatk-bridge2.0-0 libatk-wrapper-java
  libatk-wrapper-java-jni libatk1.0-0 libatk1.0-data libatspi2.0-0
  libgail-common libgail18 libgtk2.0-0 libgtk2.0-bin libgtk2.0-common
  librsvg2-common libxcomposite1 libxt-dev libxtst6 libxxf86dga1
  openjdk-17-jdk openjdk-17-jdk-headless openjdk-17-jre
  openjdk-17-jre-headless session-migration x11-utils
The following packages will be upgraded:
  wget
1 upgraded, 26 newly installed, 0 to remove and 10 not upgraded.
Need to get 129 MB of archives.
After this operation, 297 MB of additional disk space will be used.
Get:1 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 wget amd64 1.21.2-2ubuntu1.5 [339 kB]
Get:2 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatspi2.0-0 amd64 2.44.0-3 [80.9 kB]
Get:3 http://archive.ubuntu.com/ubuntu jammy/main amd64 libxtst6 amd64 2:1.2.3-1build4 [13.4 kB]
Get:4 http://archive.ubuntu.com/ubuntu jammy/main amd64 session-migration amd64 0.3.6 [9,774 B]
Get:5 http://archive.ubuntu.com/ubuntu jammy/main amd64 gsettings-desktop-schemas all 42.0-1ubuntu1 [31.1 kB]
Get:6 http://archive.ubuntu.com/ubuntu jammy/main amd64 at-spi2-core amd64 2.44.0-3 [54.4 kB]
Get:7 http://archive.ubuntu.com/ubuntu jammy/main amd64 fonts-dejavu-core all 2.37-2build1 [1,041 kB]
Get:8 http://archive.ubuntu.com/ubuntu jammy/main amd64 fonts-dejavu-extra all 2.37-2build1 [2,041 kB]
Get:9 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatk1.0-data all 2.36.0-3build1 [2,824 B]
Get:10 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatk1.0-0 amd64 2.36.0-3build1 [51.9 kB]
Get:11 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatk-bridge2.0-0 amd64 2.38.0-3 [66.6 kB]
Get:12 http://archive.ubuntu.com/ubuntu jammy/main amd64 libxcomposite1 amd64 1:0.4.5-1build2 [7,192 B]
Get:13 http://archive.ubuntu.com/ubuntu jammy/main amd64 libxxf86dga1 amd64 2:1.1.5-0ubuntu3 [12.6 kB]
Get:14 http://archive.ubuntu.com/ubuntu jammy/main amd64 x11-utils amd64 7.7+5build2 [206 kB]
Get:15 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatk-wrapper-java all 0.38.0-5build1 [53.1 kB]
Get:16 http://archive.ubuntu.com/ubuntu jammy/main amd64 libatk-wrapper-java-jni amd64 0.38.0-5build1 [49.0 kB]
Get:17 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 libgtk2.0-common all 2.24.33-2ubuntu2.1 [125 kB]
Get:18 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 libgtk2.0-0 amd64 2.24.33-2ubuntu2.1 [2,038 kB]
Get:19 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 libgail18 amd64 2.24.33-2ubuntu2.1 [15.9 kB]
Get:20 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 libgail-common amd64 2.24.33-2ubuntu2.1 [132 kB]
Get:21 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 libgtk2.0-bin amd64 2.24.33-2ubuntu2.1 [7,936 B]
Get:22 http://archive.ubuntu.com/ubuntu jammy-updates/main amd64 librsvg2-common amd64 2.52.5+dfsg-3ubuntu0.2 [17.7 kB]
Get:23 http://archive.ubuntu.com/ubuntu jammy/main amd64 libxt-dev amd64 1:1.2.1-1 [396 kB]
Get:24 http://archive.ubuntu.com/ubuntu jammy-updates/universe amd64 openjdk-17-jre-headless amd64 17.0.19+10-1~22.04.2 [48.4 MB]
Get:25 http://archive.ubuntu.com/ubuntu jammy-updates/universe amd64 openjdk-17-jre amd64 17.0.19+10-1~22.04.2 [238 kB]
Get:26 http://archive.ubuntu.com/ubuntu jammy-updates/universe amd64 openjdk-17-jdk-headless amd64 17.0.19+10-1~22.04.2 [71.5 MB]
Get:27 http://archive.ubuntu.com/ubuntu jammy-updates/universe amd64 openjdk-17-jdk amd64 17.0.19+10-1~22.04.2 [2,477 kB]
Fetched 129 MB in 1s (134 MB/s)        
(Reading database ... 118422 files and directories currently installed.)
Preparing to unpack .../00-wget_1.21.2-2ubuntu1.5_amd64.deb ...
Unpacking wget (1.21.2-2ubuntu1.5) over (1.21.2-2ubuntu1.4) ...
Selecting previously unselected package libatspi2.0-0:amd64.
Preparing to unpack .../01-libatspi2.0-0_2.44.0-3_amd64.deb ...
Unpacking libatspi2.0-0:amd64 (2.44.0-3) ...
Selecting previously unselected package libxtst6:amd64.
Preparing to unpack .../02-libxtst6_2%3a1.2.3-1build4_amd64.deb ...
Unpacking libxtst6:amd64 (2:1.2.3-1build4) ...
Selecting previously unselected package session-migration.
Preparing to unpack .../03-session-migration_0.3.6_amd64.deb ...
Unpacking session-migration (0.3.6) ...
Selecting previously unselected package gsettings-desktop-schemas.
Preparing to unpack .../04-gsettings-desktop-schemas_42.0-1ubuntu1_all.deb ...
Unpacking gsettings-desktop-schemas (42.0-1ubuntu1) ...
Selecting previously unselected package at-spi2-core.
Preparing to unpack .../05-at-spi2-core_2.44.0-3_amd64.deb ...
Unpacking at-spi2-core (2.44.0-3) ...
Selecting previously unselected package fonts-dejavu-core.
Preparing to unpack .../06-fonts-dejavu-core_2.37-2build1_all.deb ...
Unpacking fonts-dejavu-core (2.37-2build1) ...
Selecting previously unselected package fonts-dejavu-extra.
Preparing to unpack .../07-fonts-dejavu-extra_2.37-2build1_all.deb ...
Unpacking fonts-dejavu-extra (2.37-2build1) ...
Selecting previously unselected package libatk1.0-data.
Preparing to unpack .../08-libatk1.0-data_2.36.0-3build1_all.deb ...
Unpacking libatk1.0-data (2.36.0-3build1) ...
Selecting previously unselected package libatk1.0-0:amd64.
Preparing to unpack .../09-libatk1.0-0_2.36.0-3build1_amd64.deb ...
Unpacking libatk1.0-0:amd64 (2.36.0-3build1) ...
Selecting previously unselected package libatk-bridge2.0-0:amd64.
Preparing to unpack .../10-libatk-bridge2.0-0_2.38.0-3_amd64.deb ...
Unpacking libatk-bridge2.0-0:amd64 (2.38.0-3) ...
Selecting previously unselected package libxcomposite1:amd64.
Preparing to unpack .../11-libxcomposite1_1%3a0.4.5-1build2_amd64.deb ...
Unpacking libxcomposite1:amd64 (1:0.4.5-1build2) ...
Selecting previously unselected package libxxf86dga1:amd64.
Preparing to unpack .../12-libxxf86dga1_2%3a1.1.5-0ubuntu3_amd64.deb ...
Unpacking libxxf86dga1:amd64 (2:1.1.5-0ubuntu3) ...
Selecting previously unselected package x11-utils.
Preparing to unpack .../13-x11-utils_7.7+5build2_amd64.deb ...
Unpacking x11-utils (7.7+5build2) ...
Selecting previously unselected package libatk-wrapper-java.
Preparing to unpack .../14-libatk-wrapper-java_0.38.0-5build1_all.deb ...
Unpacking libatk-wrapper-java (0.38.0-5build1) ...
Selecting previously unselected package libatk-wrapper-java-jni:amd64.
Preparing to unpack .../15-libatk-wrapper-java-jni_0.38.0-5build1_amd64.deb ...
Unpacking libatk-wrapper-java-jni:amd64 (0.38.0-5build1) ...
Selecting previously unselected package libgtk2.0-common.
Preparing to unpack .../16-libgtk2.0-common_2.24.33-2ubuntu2.1_all.deb ...
Unpacking libgtk2.0-common (2.24.33-2ubuntu2.1) ...
Selecting previously unselected package libgtk2.0-0:amd64.
Preparing to unpack .../17-libgtk2.0-0_2.24.33-2ubuntu2.1_amd64.deb ...
Unpacking libgtk2.0-0:amd64 (2.24.33-2ubuntu2.1) ...
Selecting previously unselected package libgail18:amd64.
Preparing to unpack .../18-libgail18_2.24.33-2ubuntu2.1_amd64.deb ...
Unpacking libgail18:amd64 (2.24.33-2ubuntu2.1) ...
Selecting previously unselected package libgail-common:amd64.
Preparing to unpack .../19-libgail-common_2.24.33-2ubuntu2.1_amd64.deb ...
Unpacking libgail-common:amd64 (2.24.33-2ubuntu2.1) ...
Selecting previously unselected package libgtk2.0-bin.
Preparing to unpack .../20-libgtk2.0-bin_2.24.33-2ubuntu2.1_amd64.deb ...
Unpacking libgtk2.0-bin (2.24.33-2ubuntu2.1) ...
Selecting previously unselected package librsvg2-common:amd64.
Preparing to unpack .../21-librsvg2-common_2.52.5+dfsg-3ubuntu0.2_amd64.deb ...
Unpacking librsvg2-common:amd64 (2.52.5+dfsg-3ubuntu0.2) ...
Selecting previously unselected package libxt-dev:amd64.
Preparing to unpack .../22-libxt-dev_1%3a1.2.1-1_amd64.deb ...
Unpacking libxt-dev:amd64 (1:1.2.1-1) ...
Selecting previously unselected package openjdk-17-jre-headless:amd64.
Preparing to unpack .../23-openjdk-17-jre-headless_17.0.19+10-1~22.04.2_amd64.deb ...
Unpacking openjdk-17-jre-headless:amd64 (17.0.19+10-1~22.04.2) ...
Selecting previously unselected package openjdk-17-jre:amd64.
Preparing to unpack .../24-openjdk-17-jre_17.0.19+10-1~22.04.2_amd64.deb ...
Unpacking openjdk-17-jre:amd64 (17.0.19+10-1~22.04.2) ...
Selecting previously unselected package openjdk-17-jdk-headless:amd64.
Preparing to unpack .../25-openjdk-17-jdk-headless_17.0.19+10-1~22.04.2_amd64.deb ...
Unpacking openjdk-17-jdk-headless:amd64 (17.0.19+10-1~22.04.2) ...
Selecting previously unselected package openjdk-17-jdk:amd64.
Preparing to unpack .../26-openjdk-17-jdk_17.0.19+10-1~22.04.2_amd64.deb ...
Unpacking openjdk-17-jdk:amd64 (17.0.19+10-1~22.04.2) ...
Setting up session-migration (0.3.6) ...
Created symlink /etc/systemd/user/graphical-session-pre.target.wants/session-migration.service → /usr/lib/systemd/user/session-migration.service.
Setting up wget (1.21.2-2ubuntu1.5) ...
Setting up libxtst6:amd64 (2:1.2.3-1build4) ...
Setting up libxxf86dga1:amd64 (2:1.1.5-0ubuntu3) ...
Setting up libatspi2.0-0:amd64 (2.44.0-3) ...
Setting up libxt-dev:amd64 (1:1.2.1-1) ...
Setting up fonts-dejavu-core (2.37-2build1) ...
Setting up librsvg2-common:amd64 (2.52.5+dfsg-3ubuntu0.2) ...
Setting up openjdk-17-jre-headless:amd64 (17.0.19+10-1~22.04.2) ...
Setting up libatk1.0-data (2.36.0-3build1) ...
Setting up fonts-dejavu-extra (2.37-2build1) ...
Setting up libgtk2.0-common (2.24.33-2ubuntu2.1) ...
Setting up libatk1.0-0:amd64 (2.36.0-3build1) ...
Setting up libxcomposite1:amd64 (1:0.4.5-1build2) ...
Setting up gsettings-desktop-schemas (42.0-1ubuntu1) ...
Setting up libgtk2.0-0:amd64 (2.24.33-2ubuntu2.1) ...
Setting up libatk-bridge2.0-0:amd64 (2.38.0-3) ...
Setting up openjdk-17-jdk-headless:amd64 (17.0.19+10-1~22.04.2) ...
Setting up libgail18:amd64 (2.24.33-2ubuntu2.1) ...
Setting up libgtk2.0-bin (2.24.33-2ubuntu2.1) ...
Setting up x11-utils (7.7+5build2) ...
Setting up libatk-wrapper-java (0.38.0-5build1) ...
Setting up libgail-common:amd64 (2.24.33-2ubuntu2.1) ...
Setting up openjdk-17-jre:amd64 (17.0.19+10-1~22.04.2) ...
Setting up openjdk-17-jdk:amd64 (17.0.19+10-1~22.04.2) ...
update-alternatives: using /usr/lib/jvm/java-17-openjdk-amd64/bin/jconsole to provide /usr/bin/jconsole (jconsole) in auto mode
Setting up libatk-wrapper-java-jni:amd64 (0.38.0-5build1) ...
Processing triggers for libgdk-pixbuf-2.0-0:amd64 (2.42.8+dfsg-1ubuntu0.5) ...
Processing triggers for mailcap (3.70+nmu1ubuntu1.22.04.1) ...
Processing triggers for fontconfig (2.13.1-4.2ubuntu5) ...
Processing triggers for hicolor-icon-theme (0.17-2) ...
Processing triggers for libglib2.0-0:amd64 (2.72.4-0ubuntu2.9) ...
Processing triggers for libc-bin (2.35-0ubuntu3.14) ...

/sbin/ldconfig.real: /usr/local/lib/libtbbmalloc_proxy.so.2 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libur_adapter_level_zero_v2.so.0 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libtbbbind_2_5.so.3 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libtbbmalloc.so.2 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libur_loader.so.0 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libur_adapter_level_zero.so.0 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libtcm.so.1 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libhwloc.so.15 is not a symbolic link

/sbin/ldconfig.real: /usr/local/lib/libtbbbind_2_0.so.3 is not a symbolic link

Processing triggers for man-db (2.10.2-1) ...
Setting up at-spi2-core (2.44.0-3) ...
[ OK ] Base packages installed.
[INFO] Using JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
openjdk version "17.0.19" 2026-04-21
OpenJDK Runtime Environment (build 17.0.19+10-1-22.04.2-Ubuntu)
OpenJDK 64-Bit Server VM (build 17.0.19+10-1-22.04.2-Ubuntu, mixed mode, sharing)
[ OK ] OpenJDK 17.0.19 configured.
[INFO] Downloading Android command-line tools 15859902...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     71  173M   71  123M    0     0   232M      0 --:--:-- --:--:-- --:--:--  23100  173M  100  173M    0     0   238M      0 --:--:-- --:--:-- --:--:--  238M
[ OK ] Android command-line tools installed.
[INFO] Accepting Android SDK licenses...
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

[ OK ] Android SDK licenses accepted.
[ OK ] Android SDK license step completed.
[INFO] Installing Android SDK packages...
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

Loading package information...                                              Loading local repository...                                                 [                                       ] 3% Loading local repository...    ndroid-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 53% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 54% Unzipping... android-13/data/r[=====================                  ] 55% Unzipping... android-13/data/r[=====================                  ] 55% Unzipping... android-13/data/r[=====================                  ] 55% Unzipping... android-13/data/r[=====================                  ] 55% Unzipping... android-13/data/c[=====================                  ] 55% Unzipping... android-13/data/a[=====================                  ] 55% Unzipping... android-13/sdk.pr[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/skins/[=====================                  ] 55% Unzipping... android-13/framew[===========================            ] 70% Unzipping... android-13/framew[===========================            ] 70% Installing Android SDK Platfor[===========================            ] 70% Downloading platform-tools_r37[============================           ] 70% Downloading platform-tools_r37[============================           ] 71% Downloading platform-tools_r37[============================           ] 72% Downloading platform-tools_r37[=============================          ] 73% Downloading platform-tools_r37[=============================          ] 74% Downloading platform-tools_r37[=============================          ] 75% Downloading platform-tools_r37[==============================         ] 75% Downloading platform-tools_r37[==============================         ] 76% Downloading platform-tools_r37[==============================         ] 77% Downloading platform-tools_r37[==============================         ] 77% Unzipping... android-13/framew[==============================         ] 77% Unzipping... platform-tools/NO[===============================        ] 78% Unzipping... platform-tools/NO[===============================        ] 78% Unzipping... platform-tools/ad[===============================        ] 79% Unzipping... platform-tools/ad[===============================        ] 80% Unzipping... platform-tools/ad[================================       ] 80% Unzipping... platform-tools/ad[================================       ] 81% Unzipping... platform-tools/ad[================================       ] 81% Unzipping... platform-tools/et[================================       ] 82% Unzipping... platform-tools/et[================================       ] 82% Unzipping... platform-tools/fa[=================================      ] 83% Unzipping... platform-tools/fa[=================================      ] 83% Unzipping... platform-tools/hp[=================================      ] 83% Unzipping... platform-tools/li[=================================      ] 83% Unzipping... platform-tools/ma[=================================      ] 83% Unzipping... platform-tools/mk[=================================      ] 84% Unzipping... platform-tools/mk[=================================      ] 84% Unzipping... platform-tools/so[=================================      ] 84% Unzipping... platform-tools/sq[=================================      ] 85% Unzipping... platform-tools/sq[=======================================] 100% Unzipping... platform-tools/sqlit

[ OK ] Android SDK packages installed.
[INFO] Downloading Gradle 8.4...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--    100   169  100   169    0     0   2190      0 --:--:-- --:--:-- --:--:--  2194
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--      0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     0
 53  124M   53 66.5M    0     0  45.5M      0  0:00:02  0:00:01  0:00:01 45.100  124M  100  124M    0     0  61.8M      0  0:00:02  0:00:02 --:--:--  104M
[ OK ] Gradle 8.4 installed.
[INFO] Downloading Kotlin compiler 1.9.0...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--      0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     0
  0 76.3M    0  191k    0     0   239k      0  0:05:26 --:--:--  0:05:26  23 65 76.3M   65 50.0M    0     0  27.6M      0  0:00:02  0:00:01  0:00:01 49.100 76.3M  100 76.3M    0     0  28.7M      0  0:00:02  0:00:02 --:--:-- 41.0M
[ OK ] Kotlin compiler 1.9.0 installed.
[INFO] Writing persistent Colab environment file...
[ OK ] Environment file created at /root/.android-colab-env.

============================================================
 Verifying Android build environment
============================================================
[INFO] Java:
openjdk version "17.0.19" 2026-04-21
OpenJDK Runtime Environment (build 17.0.19+10-1-22.04.2-Ubuntu)
OpenJDK 64-Bit Server VM (build 17.0.19+10-1-22.04.2-Ubuntu, mixed mode, sharing)
[ OK ] Java 17.0.19

[INFO] Gradle:

Welcome to Gradle 8.4!

Here are the highlights of this release:
 - Compiling and testing with Java 21
 - Faster Java compilation on Windows
 - Role focused dependency configurations creation

For more details see https://docs.gradle.org/8.4/release-notes.html


------------------------------------------------------------
Gradle 8.4
------------------------------------------------------------

Build time:   2023-10-04 20:52:13 UTC
Revision:     e9251e572c9bd1d01e503a0dfdf43aedaeecdc3f

Kotlin:       1.9.10
Groovy:       3.0.17
Ant:          Apache Ant(TM) version 1.10.13 compiled on January 4 2023
JVM:          17.0.19 (Ubuntu 17.0.19+10-1-22.04.2-Ubuntu)
OS:           Linux 6.6.122+ amd64
[ OK ] Gradle 8.4

[INFO] Kotlin:
info: kotlinc-jvm 1.9.0 (JRE 17.0.19+10-1-22.04.2-Ubuntu)
[ OK ] Kotlin compiler 1.9.0

[INFO] ADB:
Android Debug Bridge version 1.0.41
Version 37.0.1-15733141
Installed as /root/android-sdk/platform-tools/adb
Running on Linux 6.6.122+ (x86_64)

[INFO] SDK manager:
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

22.0

[ OK ] Required Android SDK packages verified.

[INFO] Installed Android SDK packages:
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

Loading package information...                                              Loading local repository...                                                 [=========                              ] 25% Loading local repository...   Installed packages:
  Path                 | Version | Description                    | Location            
  -------              | ------- | -------                        | -------             
  build-tools;33.0.2   | 33.0.2  | Android SDK Build-Tools 33.0.2 | build-tools/33.0.2  
  platform-tools       | 37.0.1  | Android SDK Platform-Tools     | platform-tools      
  platforms;android-33 | 3       | Android SDK Platform 33        | platforms/android-33


============================================================
 Environment ready
============================================================

Installed:
  JDK 17
  Android SDK command-line tools
  Android platform-tools / adb
  Android SDK android-33
  Android Build-Tools 33.0.2
  Gradle 8.4
  Kotlin compiler 1.9.0
  Git

Environment variables:
  JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
  ANDROID_SDK_ROOT=/root/android-sdk
  GRADLE_HOME=/root/.android-colab/gradle-8.4
  KOTLIN_HOME=/root/.android-colab/kotlin-1.9.0

IMPORTANT:
  This script does NOT invent a project-specific ./gradlew.
  ./gradlew belongs to your Android project and should be committed
  to Git together with gradle/wrapper/gradle-wrapper.jar and
  gradle/wrapper/gradle-wrapper.properties.

After pulling your repository:

  source ~/.android-colab-env
  cd <your-project>
  ./gradlew --version
  ./gradlew assembleDebug

============================================================
/content# ls
android-build.sh   sample_data             sync-project.sh
create-android.sh  setup-android-colab.sh
/content# 
[0] 0:bash*                                   "93ffd5caa1b1" 20:49 21-Aug-26




# Sync-project.sh:

/content# REPO="https://github.com/nait-furry/cam-service.git"
/content# $REPO
-bash: https://github.com/nait-furry/cam-service.git: No such file or directory
/content# ls
android-build.sh   sample_data             sync-project.sh
create-android.sh  setup-android-colab.sh
/content# ./sync-project.sh $REPO
[INFO] Cloning repository...
Cloning into '/content/android-project'...
remote: Enumerating objects: 51, done.
remote: Counting objects: 100% (51/51), done.
remote: Compressing objects: 100% (40/40), done.
remote: Total 51 (delta 1), reused 51 (delta 1), pack-reused 0 (from 0)
Receiving objects: 100% (51/51), 71.91 KiB | 1.80 MiB/s, done.
Resolving deltas: 100% (1/1), done.

============================================================
 Project synchronized
============================================================
Location : /content/android-project
Branch   : main
Commit   : cf7c116
Remote   : https://github.com/nait-furry/cam-service.git
============================================================

[INFO] Working tree:
## main...origin/main

[INFO] Project files ready for ./gradlew.
/content# 
[0] 0:bash*                                   "93ffd5caa1b1" 20:53 21-Aug-26




# Android-build.sh:

/content# ./android-build.sh tasks
[INFO] Creating local.properties with Android SDK location.
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
[INFO] Running: ./gradlew tasks

Downloading https://services.gradle.org/distributions/gradle-8.7-bin.zip
............10%.............20%.............30%.............40%............50%.............60%.............70%.............80%.............90%..........
..100%

Welcome to Gradle 8.7!

Here are the highlights of this release:
 - Compiling and testing with Java 22
 - Cacheable Groovy script compilation
 - New methods in lazy collection properties

For more details see https://docs.gradle.org/8.7/release-notes.html

Starting a Gradle Daemon (subsequent builds will be faster)
<-------------> 0% EXECUTING [57s]
> IDLE
> :tasks

 about the used Kotlin tooling
buildNeeded - Assembles and tests this project and all projects it depends on.
bundle - Assemble bundles for all the variants.
clean - Deletes the build directory.
compileDebugAndroidTestSources
compileDebugSources
compileDebugUnitTestSources
compileReleaseSources
compileReleaseUnitTestSources

Build Setup tasks
-----------------
init - Initializes a new Gradle build.
wrapper - Generates Gradle wrapper files.

Help tasks
----------
buildEnvironment - Displays all buildscript dependencies declared in root project 'CamService'.
dependencies - Displays all dependencies declared in root project 'CamService'.
dependencyInsight - Displays the insight into a specific dependency in root project 'CamServi
installDebug - Installs the Debug build.
installDebugAndroidTest - Installs the android (on device) tests for the Debug build.
uninstallAll - Uninstall all applications.
uninstallDebug - Uninstalls the Debug build.
uninstallDebugAndroidTest - Uninstalls the android (on device) tests for the Debug build.
uninstallRelease - Uninstalls the Release build.

Verification tasks
------------------
check - Runs all checks.
checkJetifier - Checks whether Jetifier is needed for the current project
checkKotlinGradlePluginConfigurationErrors - Checks that Kotlin Gradle Plugin hasn't reported project configuration errors, failing otherwise. This task always runs before compileKotlin* or similar tasks.
connectedAndroidTest - Installs and runs instrumentation tests for all flavors on connected devices.
connectedCheck - Runs all device checks on currently connected devices.
connectedDebugAndroidTest - Installs and runs the tests for debug on connected devices.
deviceAndroidTest - Installs and runs instrumentation tests using all Device Providers.
deviceCheck - Runs all device checks using Device Providers and Test Servers.
lint - Runs lint on the default variant.
lintDebug - Print text output from the corresponding lint report task
lintFix - Runs lint on the default variant and applies any safe suggestions to the source code.
lintRelease - Print text output from the corresponding lint report task
lintVitalRelease - Print text output from the corresponding lint report task
test - Run unit tests for all variants.
testDebugUnitTest - Run unit tests for the debug build.
testReleaseUnitTest - Run unit tests for the release build.
updateLintBaseline - Updates the lint baseline using the default variant.

To see all tasks and more detail, run gradlew tasks --all

To see more detail about a task, run gradlew help --task <task>

BUILD SUCCESSFUL in 1m 4s
1 actionable task: 1 executed

[ OK ] Gradle command completed successfully.
/content# ls
android-build.sh  create-android.sh  setup-android-colab.sh
android-project   sample_data        sync-project.sh
/content# ./android-build.sh build
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
[INFO] Running: ./gradlew assembleDebug

This version only understands SDK XML versions up to 3 but an SDK XML file of version 4 was encountered. This can happen if you use versions of Android Studio and the command-line tools that were released at different times.
Checking the license for package Android SDK Build-Tools 34 in /root/android-sdk/licenses
License for package Android SDK Build-Tools 34 accepted.
Preparing "Install Android SDK Build-Tools 34 v.34.0.0".
"Install Android SDK Build-Tools 34 v.34.0.0" ready.
Installing Android SDK Build-Tools 34 in /root/android-sdk/build-tools/34.0.0
"Install Android SDK Build-Tools 34 v.34.0.0" complete.
"Install Android SDK Build-Tools 34 v.34.0.0" finished.
Checking the license for package Android SDK Platform 34 in /root/android-sdk/licenses
License for package Android SDK Platform 34 accepted.
Preparing "Install Android SDK Platform 34 (revision 3)".
"Install Android SDK Platform 34 (revision 3)" ready.
Installing Android SDK Platform 34 in /root/android-sdk/platforms/android-34
"Install Android SDK Platform 34 (revision 3)" complete.
"Install Android SDK Platform 34 (revision 3)" finished.

> Task :app:compileDebugKotlin
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:229:16 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java

BUILD SUCCESSFUL in 1m 24s
35 actionable tasks: 35 executed

[ OK ] Gradle command completed successfully.

[ OK ] Debug APK:
  /content/android-project/app/build/outputs/apk/debug/app-debug.apk

To download it from Colab, use the Colab file browser or:
"Install Android SDK Platform 34 (revision 3)" finished.

> Task :app:compileDebugKotlin                                             
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is dep"Install Android SDK Platform 34 (revision 3)" finished.

   
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is depw: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is depw: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is depw: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is depw: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is depreSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. DepaptureSession((Mutable)List<Surface!>, CameraCaptureSssion.StateCallback, Handler?): Unit' is deprecated. tureSession.StateCallback, Handler?): Unit' is deprecCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:229:16 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java

BUILD SUCCESSFUL in 1m 24s                                                 
35 actionable tasks: 35 executed                                           

[ OK ] Gradle command completed successfully.
"Install Android SDK Platform 34 (revision 3)" complete.
"Install Android SDK Platform 34 (revision 3)" finished.

> Task :app:compileDebugKotlin                                             
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:139:24 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java
w: file:///content/android-project/app/src/main/java/com/termux/camera/service/CameraController.kt:229:16 'createCaptureSession((Mutable)List<Surface!>, CameraCaptureSession.StateCallback, Handler?): Unit' is deprecated. Deprecated in Java

BUILD SUCCESSFUL in 1m 24s                                                 
35 actionable tasks: 35 executed                                           

[ OK ] Gradle command completed successfully.

[ OK ] Debug APK:
  /content/android-project/app/build/outputs/apk/debug/app-debug.apk

To download it from Colab, use the Colab file browser or:
  python/Colab download mechanism for this path
/content#
/content#
/content# 
































# mounting google drive:

from google.colab import drive
drive.mount('/content/drive')

# Downloading to google_Drive:

import shutil
import os

# Define the source path of the APK file
source_apk_path = '/content/android-project/app/build/outputs/apk/debug/app-debug.apk'

# Define the destination folder in Google Drive
destination_folder = '/content/drive/MyDrive/colab_files/'

# Create the destination folder if it doesn't exist
os.makedirs(destination_folder, exist_ok=True)

# Define the full destination path, keeping the original filename
destination_apk_path = os.path.join(destination_folder, os.path.basename(source_apk_path))

# Copy the APK file to Google Drive
shutil.copy(source_apk_path, destination_apk_path)

print(f"APK file saved successfully from {source_apk_path} to {destination_apk_path}")







# https://github.com/nait-furry/cam-service.git:


/content# REPO="https://github.com/nait-furry/cam-service.git"
/content# $REPO
-bash: https://github.com/nait-furry/cam-service.git: No such file or directory
/content# ./sync-project.sh $REPO
[INFO] Cloning repository...
Cloning into '/content/android-project'...
remote: Enumerating objects: 55, done.
remote: Counting objects: 100% (55/55), done.
remote: Compressing objects: 100% (42/42), done.
remote: Total 55 (delta 3), reused 54 (delta 2), pack-reused 0 (from 0)
Receiving objects: 100% (55/55), 72.24 KiB | 14.45 MiB/s, done.
Resolving deltas: 100% (3/3), done.
[ERROR] Repository does not contain ./gradlew. This does not appear to be a complete Gradle project.
/content# 


/content# git clone $REPO
Cloning into 'cam-service'...
remote: Enumerating objects: 55, done.
remote: Counting objects: 100% (55/55), done.
remote: Compressing objects: 100% (42/42), done.
remote: Total 55 (delta 3), reused 54 (delta 2), pack-reused 0 (from 0)
Receiving objects: 100% (55/55), 72.24 KiB | 24.08 MiB/s, done.
Resolving deltas: 100% (3/3), done.

/content# ls
android-build.sh  cam-service  sample_data             sync-project.sh
android-project   drive        setup-android-colab.sh
/content# tree cam-service/
cam-service/
├── app
│   └── src
│       └── main
│           ├── AndroidManifest.xml
│           ├── java
│           │   └── com
│           │       └── termux
│           │           └── camera
│           │               ├── analysis
│           │               │   ├── ExposureAnalyzer.kt
│           │               │   └── ObstructionDetector.kt
│           │               ├── service
│           │               │   ├── BurstScheduler.kt
│           │               │   ├── CameraCommandReceiver.kt
│           │               │   ├── CameraController.kt
│           │               │   ├── CameraForegroundService.kt
│           │               │   ├── CameraSettings.kt
│           │               │   └── VideoRecorder.kt
│           │               ├── shell
│           │               │   └── ScriptExecutor.kt
│           │               ├── tiles
│           │               │   └── CameraTileService.kt
│           │               └── ui
│           │                   └── SettingsActivity.kt
│           └── res
│               ├── drawable
│               │   └── ic_qs_camera.xml
│               └── values
│                   ├── strings.xml
│                   └── styles.xml
├── camera_log.md
├── debug_report.md
├── docs.md
├── project.md
├── README.md
├── README_SUMMARY.md
├── REFACTOR_IMPLEMENTATION.md
└── template.md

15 directories, 23 files
/content#





#  android-build.sh:

### How the Build System Handles Gradle

* **The Role of the Gradle Wrapper**: The generated `gradlew` script and `gradle-wrapper.jar` act as a bootstrapper. When you run `./gradlew assembleDebug`, the wrapper automatically detects if Gradle 9.5.0 is cached locally. If it is not present, the wrapper automatically downloads the exact Gradle ZIP file declared in `gradle-wrapper.properties` and unpacks it into `~/.gradle/wrapper/dists/`.


* **No Standalone Installation Needed**: You do not need to install Gradle via `apt`, `brew`, or manual path setups on your machine. Using `./gradlew` ensures every environment uses the identical Gradle runtime automatically.


### Summary of What Gets Downloaded

1. **At Initialization (`ensure_gradle_wrapper`)**: Downloads only `gradle-wrapper.jar` (~60 KB).

2. **On First Build (`./gradlew assembleDebug`)**: The wrapper downloads the target Gradle runtime (~150 MB ZIP) once and caches it for all future builds.


### Key Adjustments Made

* **Gradle Version**: Configured `gradle-wrapper.properties` to target `gradle-9.5.0-bin.zip` to match your canonical template toolchain specifications.

* **Jar Source**: Fetched the corresponding `v9.5.0` binary `gradle-wrapper.jar` directly into `gradle/wrapper/`.

* **Required Structure**: Dynamically provisions `gradlew`, `gradlew.bat`, `gradle/`, and `gradle/wrapper/` in the project directory when executed remotely.









# setup-android.sh:


Processing triggers for man-db (2.10.2-1) ...
Setting up at-spi2-core (2.44.0-3) ...
[ OK ] Base packages installed.
[INFO] Using JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
openjdk version "17.0.20" 2026-07-21
OpenJDK Runtime Environment (build 17.0.20+8-1-22.04-Ubuntu)
OpenJDK 64-Bit Server VM (build 17.0.20+8-1-22.04-Ubuntu, mixed mode, sharing)
[ OK ] OpenJDK 17.0.20 configured.
[INFO] Downloading Android command-line tools 15859902...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
100  173M  100  173M    0     0   148M      0  0:00:01  0:00:01 --:--:--  148M
[ OK ] Android command-line tools installed.
[INFO] Accepting Android SDK licenses...
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

[ OK ] Android SDK licenses accepted.
[ OK ] Android SDK license step completed.
[INFO] Installing Android SDK packages...
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

[=======================================] 100% Unzipping... platform-tools/sqlit

[ OK ] Android SDK packages installed.
[INFO] Downloading Gradle 8.4...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
100   169  100   169    0     0   1017      0 --:--:-- --:--:-- --:--:--  1018
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     0
100  124M  100  124M    0     0  54.4M      0  0:00:02  0:00:02 --:--:-- 70.5M
[ OK ] Gradle 8.4 installed.
[INFO] Downloading Kotlin compiler 1.9.0...
  % Total    % Received % Xferd  Average Speed   Time    Time     Time  Current
                                 Dload  Upload   Total   Spent    Left  Speed
  0     0    0     0    0     0      0      0 --:--:-- --:--:-- --:--:--     0
100 76.3M  100 76.3M    0     0  75.1M      0  0:00:01  0:00:01 --:--:-- 75.1M
[ OK ] Kotlin compiler 1.9.0 installed.
[INFO] Writing persistent Colab environment file...
[ OK ] Environment file created at /root/.android-colab-env.

============================================================
 Verifying Android build environment
============================================================
[INFO] Java:
openjdk version "17.0.20" 2026-07-21
OpenJDK Runtime Environment (build 17.0.20+8-1-22.04-Ubuntu)
OpenJDK 64-Bit Server VM (build 17.0.20+8-1-22.04-Ubuntu, mixed mode, sharing)
[ OK ] Java 17.0.20

[INFO] Gradle:

Welcome to Gradle 8.4!

Here are the highlights of this release:
 - Compiling and testing with Java 21
 - Faster Java compilation on Windows
 - Role focused dependency configurations creation

For more details see https://docs.gradle.org/8.4/release-notes.html


------------------------------------------------------------
Gradle 8.4
------------------------------------------------------------

Build time:   2023-10-04 20:52:13 UTC
Revision:     e9251e572c9bd1d01e503a0dfdf43aedaeecdc3f

Kotlin:       1.9.10
Groovy:       3.0.17
Ant:          Apache Ant(TM) version 1.10.13 compiled on January 4 2023
JVM:          17.0.20 (Ubuntu 17.0.20+8-1-22.04-Ubuntu)
OS:           Linux 6.6.122+ amd64
[ OK ] Gradle 8.4

[INFO] Kotlin:
info: kotlinc-jvm 1.9.0 (JRE 17.0.20+8-1-22.04-Ubuntu)
[ OK ] Kotlin compiler 1.9.0

[INFO] ADB:
Android Debug Bridge version 1.0.41
Version 37.0.1-15733141
Installed as /root/android-sdk/platform-tools/adb
Running on Linux 6.6.122+ (x86_64)

[INFO] SDK manager:
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

22.0

[ OK ] Required Android SDK packages verified.

[INFO] Installed Android SDK packages:
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

Installed packages:                     ] 25% Loading local repository...       
  Path                 | Version | Description                    | Location            
  -------              | ------- | -------                        | -------             
  build-tools;33.0.2   | 33.0.2  | Android SDK Build-Tools 33.0.2 | build-tools/33.0.2  
  platform-tools       | 37.0.1  | Android SDK Platform-Tools     | platform-tools      
  platforms;android-33 | 3       | Android SDK Platform 33        | platforms/android-33


============================================================
 Environment ready
============================================================

Installed:
  JDK 17
  Android SDK command-line tools
  Android platform-tools / adb
  Android SDK android-33

  Kotlin compiler 1.9.0
  Git

Environment variables:
  JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
  ANDROID_SDK_ROOT=/root/android-sdk
  GRADLE_HOME=/root/.android-colab/gradle-8.4
  KOTLIN_HOME=/root/.android-colab/kotlin-1.9.0

IMPORTANT:
  This script does NOT invent a project-specific ./gradlew.
  ./gradlew belongs to your Android project and should be committed
  to Git together with gradle/wrapper/gradle-wrapper.jar and
  gradle/wrapper/gradle-wrapper.properties.

After pulling your repository:

  source ~/.android-colab-env
  cd <your-project>
  ./gradlew --version
  ./gradlew assembleDebug

============================================================





# COPILOT: trial1/helloWorld:


I’m checking the generated app structure against the project architecture in the attached contract so I can make the smallest correct local edits and note any architectural concerns separately.

Read 

Read 

Read 

Read 

Read 

I’ve confirmed the app is just a default starter and the architecture contract is consistent with the generated local-only source. I’m updating the app to the requested Hello World screen and adding a short notes file about the local/remote build boundary.

Replacing 48 lines with 83 lines in 


```

```


Created 

Checked , , no problems found

## ✅ Hello World app created

I updated the starter screen to a simple Compose app that:

- displays “Hello World”
- includes a button to cycle the text color
- keeps the app aligned with the project’s local-authoring / remote-build workflow

The main change is in `MainActivity.kt`.

## 📌 Architecture concern documented

I added the project note in `ARCHITECTURE_NOTES.md` to capture the main concern from the architecture contract:

- this repo is intentionally local-only source + Git-based sync
- the actual Android build toolchain is remote
- a full local Gradle/SDK build is not the expected workflow here

This matches the guidance in the attached Prompt contract rather than conventional Android Studio assumptions.

## Verification

I checked the edited Kotlin file with the workspace error checker, and it reported:

- no errors in `MainActivity.kt`
- no errors in `build.gradle.kts`

> I did not claim a full Android build pass because this project intentionally does not include the local Gradle wrapper/SDK toolchain in the repository, which is part of the remote-build design described in the documentation.

Made changes.





# sync-android.sh:

/content/COLAB-android-dev/scripts/remote# ./sync-project.sh "https://github.com/nait-furry/Android-HelloWorld.git"
[INFO] Cloning repository...
Cloning into '/content/COLAB-android-dev/scripts/remote/android-project'...
remote: Enumerating objects: 34, done.
remote: Counting objects: 100% (34/34), done.
remote: Compressing objects: 100% (21/21), done.
remote: Total 34 (delta 2), reused 34 (delta 2), pack-reused 0 (from 0)
Receiving objects: 100% (34/34), 6.18 KiB | 6.18 MiB/s, done.
Resolving deltas: 100% (2/2), done.

============================================================
 Project synchronized
============================================================
Location : /content/COLAB-android-dev/scripts/remote/android-project
Branch   : main
Commit   : af424b9
Remote   : https://github.com/nait-furry/Android-HelloWorld.git
============================================================

[INFO] Working tree:
## main...origin/main

[INFO] Project files ready for ./gradlew.
/content/COLAB-android-dev/scripts/remote# 




# Android-build.sh:

/content/COLAB-android-dev/scripts/remote# ./android-build.sh 
[INFO] Gradle Wrapper not found. Initializing Gradle Wrapper (v9.5.0)...
[INFO] Downloading gradle-wrapper.jar...
[ OK ] Gradle Wrapper files successfully created.
[INFO] Creating local.properties with Android SDK location.
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
Usage:
  ./android-build.sh <command>

Commands:
  build       Build debug APK (assembleDebug)
  debug       Build debug APK (assembleDebug)
  release     Build release APK (assembleRelease)
  test        Run JVM unit tests (test)
  lint        Run Android lint (lint)
  check       Run Gradle checks (check)
  clean       Remove generated build output (clean)
  tasks       List Gradle tasks (tasks)
  deps        Show dependency information (dependencies)
  verify      Verify the remote Android environment
  gradle ...  Run an arbitrary Gradle command through ./gradlew

Examples:
  ./android-build.sh debug
  ./android-build.sh test
  ./android-build.sh lint
  ./android-build.sh clean
  ./android-build.sh gradle :app:assembleDebug --stacktrace
/content/COLAB-android-dev/scripts/remote# ./android-build.sh build
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
[INFO] Running: ./gradlew assembleDebug

Error: Unable to access jarfile ./gradlew/../gradle/wrapper/gradle-wrapper.jar
/content/COLAB-android-dev/scripts/remote# ./android-build.sh lint
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
[INFO] Running: ./gradlew lint

Error: Unable to access jarfile ./gradlew/../gradle/wrapper/gradle-wrapper.jar
/content/COLAB-android-dev/scripts/remote# ./android-build.sh verify
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
============================================================
 Android build environment
============================================================

Project:
  PROJECT_DIR=/content/COLAB-android-dev/scripts/remote/android-project

Android SDK:
  ANDROID_HOME=/root/android-sdk
  ANDROID_SDK_ROOT=/root/android-sdk
  SDK directory exists: yes

local.properties:
sdk.dir=/root/android-sdk

Java:
openjdk version "17.0.20" 2026-07-21
OpenJDK Runtime Environment (build 17.0.20+8-1-22.04-Ubuntu)
OpenJDK 64-Bit Server VM (build 17.0.20+8-1-22.04-Ubuntu, mixed mode, sharing)

SDK Manager:
WARNING: The SDK Manager CLI tool (sdkmanager) is deprecated. Use Android CLI instead.
The 'android' binary can also be found in the cmdline-tools directory, and 'android sdk' is the replacement for 'sdkmanager'.
To learn more about the Android CLI and how to use it, see the documentation (https://d.android.com/tools/agents/android-cli)

22.0


ADB:
Android Debug Bridge version 1.0.41
Version 37.0.1-15733141
Installed as /root/android-sdk/platform-tools/adb
Running on Linux 6.6.122+ (x86_64)

Installed SDK platforms:
android-33

Installed build tools:
33.0.2

Project Gradle Wrapper:
Error: Unable to access jarfile ./gradlew/../gradle/wrapper/gradle-wrapper.jar
/content/COLAB-android-dev/scripts/remote# ls
android-build.sh  android-project  setup-android-colab.sh  sync-project.sh





# android-project:


/content/COLAB-android-dev/scripts/remote/android-project# tree ./
./
├── app
│   ├── build.gradle.kts
│   └── src
│       └── main
│           ├── AndroidManifest.xml
│           ├── java
│           │   └── com
│           │       └── example
│           │           └── helloWorld
│           │               └── MainActivity.kt
│           └── res
│               └── values
│                   ├── strings.xml
│                   └── themes.xml
├── ARCHITECTURE_NOTES.md
├── build.gradle.kts
├── gradle
│   └── wrapper
│       ├── gradle-wrapper.jar
│       └── gradle-wrapper.properties
├── gradle.properties
├── gradlew
├── gradlew.bat
├── LICENSE
├── local.properties
├── README.md
└── settings.gradle.kts

11 directories, 16 files

/content/COLAB-android-dev/scripts/remote/android-project# ls gradlew
gradlew
/content/COLAB-android-dev/scripts/remote/android-project# cat gradlew
#!/usr/bin/env sh
exec java -jar "$0/../gradle/wrapper/gradle-wrapper.jar" "$@"
/content/COLAB-android-dev/scripts/remote/android-project# cat gradle/wrapper/gradle-wrapper.jar 
!K      META-INF/LICENSEUTZ[s6~ϯhfgFI}RcU73>B$(aC,@Z=(Nu=֢swJ|gr]ΩW//e6vn(}g퇡0ro^Kϔ;< i,IJz1^
G?@$Fͼŉ+}KAgKB
              Fy)'Np_7{X!{Ed9h&rAr%պkʖ(
HL.Ì3qk7;ν&Qy|x [<',6[  FZoU,hMh*8Xwe3)         EgVGghCpJG_hFeq7¹;3pP~r/;:DEM4c-`bz@/6Ƅ2?"'
   NPn*-pc2(!iL8R@w1tXHn        RhXJJ2B@70-/k2-dqPOaga
                                                      E+        1d#XQ   4Fq^ (Q*VF?DcnE\Q+14>O
     <0rA%lfJ
Zc~^ZI|zw$W
     UV5Gȃ3n
.           тqV]k"[˒Dh3:})
bL$H2lN"KQMm7n;<xAEz>h#3ZLjDe}5yu^f˰H5腭l(uD>[_`FWPhd!R+%u
8n9:cKxi'BTS0!(hFJ&v(rzC(Ȱ#j{K|v':;d)On@dSe
        ("$}R{sF  s
ga`Xq|t q          *]<~`Vb3rqz,GeUR!38@z5eB5A#L<5e3_V'
         k}#!ЙK'X}[N#Y>B9'la5sG+X
/qe                              Z!P$PqCt-z>k= l/ѦAP
/content/COLAB-android-dev/scripts/remote/android-project# cd ..
/content/COLAB-android-dev/scripts/remote# ./android-build.sh build
[INFO] Android SDK: /root/android-sdk
[INFO] ANDROID_HOME: /root/android-sdk
[INFO] Running: ./gradlew assembleDebug

Error: Unable to access jarfile ./gradlew/../gradle/wrapper/gradle-wrapper.jar
/content/COLAB-android-dev/scripts/remote# 