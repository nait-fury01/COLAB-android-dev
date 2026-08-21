
# 1. The architecture is:


```text
                    ┌─────────────────────────┐
                    │      LOCAL KALI         │
                    │                         │
                    │  Editor                 │
                    │  Git                    │
                    │  ADB                    │
                    │  adb logcat             │
                    │  Device management      │
                    │  Project source         │
                    └────────────┬────────────┘
                                 │
                            Git (Github)push/pull
                                 │
                                 ▼
                    ┌─────────────────────────┐
                    │      GOOGLE COLAB       │
                    │                         │
                    │  Java 17                │
                    │  Android SDK            │
                    │  Gradle                 │
                    │  Kotlin compiler        │
                    │  Android build tools    │
                    │                         │
                    │  ./gradlew assembleDebug│
                    └────────────┬────────────┘
                                 │
                              APK
                                 │
                                 ▼
                    ┌─────────────────────────┐
                    │      LOCAL KALI         │
                    │                         │
                    │  adb install            │
                    │  adb logcat             │
                    │  test on phone          │
                    └─────────────────────────┘
```


### Kali

**Control plane**

* edit source
* Git
* inspect project
* run ADB
* install APK
* interact with physical Android device
* capture `logcat`
* investigate runtime problems

### Colab

**Build plane**

* Java
* Android SDK
* Gradle
* Kotlin compilation
* resource processing
* D8/R8
* APK generation
* unit tests/lint where appropriate


---

# 2. Colab is ephemeral:

A Colab runtime can disappear/reset. Therefore:

```text
Kali
 │
 │ Git
 ▼
Colab
 │
 ├── clone repository
 ├── configure environment
 ├── build
 └── produce APK
 │
 ▼
Kali
```

rather than:

```text
Kali
      ↓
Google Drive
      ↓
Colab
      ↓
permanent project
```

**Ie Git vs Google drive as Source of truth and session persistence**

---

# 3. Syncing strategy:

After editing local files for business logic:

```text
git add .
git commit
git push
```

Then on Colab:

```bash
git pull
./gradlew assembleDebug
```

This gives reproducibility.

Your repository becomes the contract between the two environments.

---

# 4. What belongs in Git?

Something like:

```text
MyApp/
│
├── app/
│   ├── src/
│   ├── build.gradle
│   └── proguard-rules.pro
│
├── gradle/
│   └── wrapper/
│       ├── gradle-wrapper.jar
│       └── gradle-wrapper.properties
│
├── build.gradle
├── settings.gradle
├── gradle.properties
├── gradlew
├── gradlew.bat
├── .gitignore
└── README.md
```

Do **not** commit:

```text
.gradle/
build/
app/build/
local.properties
*.apk
*.aab
```

`local.properties` is especially important because it describes the **local SDK installation** rather than the project.

---

# 5. Uploaded script: `create-android-project.sh` 

## Problem 1 — The Gradle wrapper is incomplete

Your script creates:

```text
gradlew
gradlew.bat
gradle/wrapper/gradle-wrapper.properties
```

but not creating:

```text
gradle/wrapper/gradle-wrapper.jar
```

The wrapper consists of the JAR, properties file, and launcher scripts. The JAR is what actually downloads/installs the requested Gradle distribution. ([Gradle Documentation][1])

So your generated project may fail when you run:

```bash
./gradlew assembleDebug
```

**Best practice:** generate the wrapper using Gradle rather than hand-writing `gradlew`.

ie:

```bash
gradle wrapper --gradle-version 8.1
```

and commit the resulting wrapper files.

---

## Problem 2 - Java/Kotlin configuration inconsistency

The script has:

```gradle
compileSdkVersion = 33
buildToolsVersion = "33.0.2"

kotlinVersion = '1.9.0'
gradleVersion = '8.1.0'
```

but the wrapper uses:

```text
gradle-8.4-bin.zip
```

So we have:

```text
AGP:       8.1.0
Gradle:    8.4
Kotlin:    1.9.0
```

So **accumulating accidental version relationships**

AGP 8.1 requires at least Gradle 8.0 and JDK 17, and Android's compatibility documentation specifically recommends the compatible Gradle/JDK combination.

The script says:

```gradle
compileOptions {
    sourceCompatibility JavaVersion.VERSION_11
    targetCompatibility JavaVersion.VERSION_11
}

kotlinOptions {
    jvmTarget = '11'
}
```

while the planned remote environment uses **Java 17**.

Those are different concepts:

```text
JDK used to run Gradle       → Java 17
Java/Kotlin target bytecode  → currently 11
```

---

# 6. The real challenge of failures.

## Class A — Build/environment errors

These happen on Colab.

Example:

```text
Could not resolve androidx.appcompat...
```

or:

```text
SDK location not found
```

or:

```text
Android Gradle plugin requires Java 17
```

or:

```text
Could not find com.android.tools.build:gradle
```

These belong to the **remote build system**.

Your response:

```text
inspect build output
        ↓
identify environment/dependency/configuration problem
        ↓
fix project/setup
        ↓
rebuild
```

---

## Class B — Compilation errors

For example:

```text
MainActivity.kt:42: unresolved reference: foo
```

The compiler is telling you exactly where your source is wrong.

This is actually one of the advantages of your architecture.

You don't need the powerful machine to understand the error.

Colab produces:

```text
> Task :app:compileDebugKotlin FAILED

MainActivity.kt:42:13
error: unresolved reference...
```

You copy/read the output locally, fix:

```text
app/src/main/java/.../MainActivity.kt
```

commit it, push it, rebuild.

---

## Class C — Runtime errors

This is where your Kali machine becomes extremely important.

Suppose the APK successfully builds:

```text
BUILD SUCCESSFUL
```

Then:

```bash
adb install -r app-debug.apk
```

The application crashes.

**Colab is no longer involved.**

You use:

```bash
adb logcat
```

or, preferably, filter the output.

For example:

```bash
adb logcat --pid=$(adb shell pidof com.example.myapp)
```

or inspect crash-related output:

```bash
adb logcat | grep -i "FATAL EXCEPTION"
```

Now you have:

```text
Android device
      ↓
ADB
      ↓
Kali
      ↓
logcat
      ↓
source code
```

This is a very clean separation.

---

# 7 Formalized workflow :

```text
                 ┌───────────────┐
                 │ EDIT          │
                 │ Kali          │
                 └───────┬───────┘
                         │
                         ▼
                 ┌───────────────┐
                 │ COMMIT        │
                 │ Git           │
                 └───────┬───────┘
                         │
                         ▼
                 ┌───────────────┐
                 │ BUILD         │
                 │ Colab         │
                 └───────┬───────┘
                         │
                  build failure?
                     /       \
                   YES       NO
                   │          │
                   ▼          ▼
              fix source    APK
                   │          │
                   └────┐     ▼
                        │   download
                        │     │
                        │     ▼
                        │   INSTALL
                        │     │
                        │     ▼
                        │   TEST
                        │     │
                        │     ▼
                        │  crash?
                        │   /   \
                        │ YES   NO
                        │  │      │
                        │  ▼      ▼
                        │ logcat  SUCCESS
                        │
                        └──→ EDIT
```


---


# 8. Colab notebook:

Something like:

```text
remote-build/
│
├── setup-colab.sh
├── build.sh
└── README.md
```

The notebook should basically do:

```bash
./setup-colab.sh
git clone ...
./build.sh
```

The `setup-colab.sh` should handle:

```text
1. Java
2. Android command-line tools
3. Android SDK
4. platform-tools
5. build-tools
6. required API
7. environment variables
8. verification
```

Then verify:

```bash
java -version
adb version
sdkmanager --version
./gradlew --version
```

The output becomes your **environment diagnostic**.

---

# 9 Self-diagnosing environment

Before building:

```bash
echo "=== JAVA ==="
java -version

echo "=== ANDROID SDK ==="
echo "$ANDROID_HOME"

echo "=== SDK PACKAGES ==="
sdkmanager --list_installed

echo "=== GRADLE ==="
./gradlew --version

echo "=== BUILD ==="
./gradlew assembleDebug --stacktrace
```

Now if the build fails, I have an environment snapshot for easier debuging.

---


# 10 Lghtweight philosophy:

Your local machine can remain:

```text
Kali
├── editor
├── Git
├── adb
├── shell
└── source code
```

Your remote environment handles:

```text
JDK
Android SDK
Gradle
Kotlin compiler
AGP
build tools
```

And the Android device handles:

```text
runtime
hardware
permissions
camera
network
sensors
etc.
```

---

# 11. Improvements: CI

The workflow can become:

```text
Kali
  │
  │ git push
  ▼
Git repository
  │
  ▼
CI/build machine
  │
  ├── ./gradlew test
  ├── ./gradlew lint
  └── ./gradlew assembleDebug
  │
  ▼
APK
```

At that point, **you don't even have to manually open Colab to build**.

---

# 12. Startup Phase:

## Prove a reproducible remote Android build pipeline.


### Milestone 1

Create your project locally.

```bash
./create-android-project.sh MyApp com.example.myapp
```

Then make it a Git repository:

```bash
git init
git add .
git commit -m "Initial Android project"
```

---

### Milestone 2

Verifying the project locally

```bash
./gradlew assembleDebug
```

This establishes:

> "The project itself works."

---

### Milestone 3

Push it.

```bash
git push
```

---

### Milestone 4

Start a fresh Colab runtime.

Install:

```text
JDK 17
Android SDK
required SDK packages
```

Clone:

```bash
git clone ...
```

Then:

```bash
./gradlew assembleDebug
```

---

### Milestone 5

Retrieve:

```text
app-debug.apk
```

---

### Milestone 6

Test.

Then:

```bash
adb install -r app-debug.apk
adb logcat
```

---

# 13. The debugging mental model

| Problem               | Where it occurs | Where you investigate |
| --------------------- | --------------- | --------------------- |
| SDK missing           | Colab           | Colab                 |
| JDK mismatch          | Colab           | Colab                 |
| Gradle failure        | Colab           | Colab                 |
| Dependency resolution | Colab           | Colab                 |
| Kotlin compilation    | Colab           | Colab                 |
| Resource compilation  | Colab           | Colab                 |
| APK packaging         | Colab           | Colab                 |
| Installation failure  | Android/ADB     | Kali                  |
| Permission problem    | Android         | Kali + device         |
| App crash             | Android runtime | Kali + `logcat`       |
| UI bug                | Android runtime | Device                |
| Network/API behavior  | Android runtime | Device + Kali         |
| Logic bug             | Android runtime | Device + `logcat`     |

Prevents the classic mistake of trying to solve a runtime problem as if it were a build problem.

---

# 14. Four stages/ To-Do :

### Stage 1 — Fix the project generator

`create-android-project.sh` cleanup:

* proper Gradle wrapper generation
* consistent AGP/Gradle/Kotlin versions
* deliberate Java/JVM configuration
* proper `.gitignore`
* avoid committing `local.properties`
* verify the generated project actually builds


### Stage 2 — Build the Colab bootstrap

Create:

```text
setup-colab.sh
```

Turns a fresh Colab runtime into an Android build environment.

### Stage 3 — Build the transfer/build workflow

Something like:

```bash
./remote-build.sh
```

eventually doing:

```text
check Git state
    ↓
push
    ↓
Colab
    ↓
clone/pull
    ↓
environment verification
    ↓
./gradlew test
    ↓
./gradlew assembleDebug
    ↓
retrieve APK
```

### Stage 4 — Build the debugging workflow

Document:

```text
build failure
      ↓
Gradle output
      ↓
diagnose
```

and:

```text
runtime failure
      ↓
adb
      ↓
logcat
      ↓
stack trace
      ↓
source
```

---



# T0 - D0:
- Gradle files: what gradle does and its respective dependencies(ie config files...); "How to use gradle"
- Gitignore file: creating shell structure locally, pushing the required files only, compile/build remotely;
  - Instead of "git clone" on colab: just import the required(locally edited) files to an already configured env... so more of "git pull" 
  - 


### On Kali

```text
CREATE project
EDIT source
EDIT resources
EDIT Gradle configuration
READ documentation
GIT
ADB
INSTALL APK
RUN app
CAPTURE LOGCAT
DEBUG runtime
```

### On Colab

```text
CLONE project
SETUP JDK
SETUP Android SDK
DOWNLOAD dependencies
RUN Gradle
COMPILE Kotlin
PROCESS resources
DEX
PACKAGE APK
RUN unit tests
PRODUCE APK
```

### On Android

```text
INSTALL APK
RUN application
USE CAMERA
EXECUTE SERVICES
TRIGGER RECEIVERS
TEST QUICK SETTINGS TILE
TEST PERMISSIONS
TEST REAL DEVICE BEHAVIOR
PRODUCE LOGS
```

 ---

  
┌──(fury㉿kali)-[~/termux/cam-service]
└─$ tree            
.
├── app
│   ├── build
...
│   ├── build.gradle
│   └── src
│       └── main
│           ├── AndroidManifest.xml
│           ├── java
│           │   └── com
│           │       └── termux
│           │           └── camera
│           │               ├── analysis
│           │               │   ├── ExposureAnalyzer.kt
│           │               │   └── ObstructionDetector.kt
│           │               ├── service
│           │               │   ├── BurstScheduler.kt
│           │               │   ├── CameraCommandReceiver.kt
│           │               │   ├── CameraController.kt
│           │               │   ├── CameraForegroundService.kt
│           │               │   ├── CameraSettings.kt
│           │               │   └── VideoRecorder.kt
│           │               ├── shell
│           │               │   └── ScriptExecutor.kt
│           │               ├── tiles
│           │               │   └── CameraTileService.kt
│           │               └── ui
│           │                   └── SettingsActivity.kt
│           └── res
│               ├── drawable
│               │   └── ic_qs_camera.xml
│               ├── values
│               │   ├── strings.xml
│               │   └── styles.xml
│               └── xml
├── build.gradle
├── camera_log.md
├── debug_report.md
├── docs.md
├── gradle
│   └── wrapper
│       ├── gradle-wrapper.jar
│       └── gradle-wrapper.properties
├── gradle.properties
├── gradlew
├── gradlew.bat


387 directories, 521 files
