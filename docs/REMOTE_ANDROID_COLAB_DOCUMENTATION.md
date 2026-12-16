# Remote Android build workflow

This guide is the source of truth for building Android apps with this repository. The local machine is for app source and configuration. Colab owns the Android toolchain and all build operations.

## Repository roles

- **Tooling repository:** this repository; contains `scripts/remote/`, `scripts/local/`, the Colab notebooks, and the canonical template.
- **App repository:** one Git repository per Android app; contains Kotlin/Java source, resources, the manifest, Gradle build configuration, and app documentation.
- **Colab runtime:** disposable checkout and build environment. It holds the generated Wrapper, SDK settings, Gradle caches, build output, and APK only while needed.

The starter copied from `/home/fury/Colab-android/Trial1` is now vendored at `templates/android-kotlin-compose-template`. The project generator uses this local copy, so creating a project does not depend on cloning a template URL. The public `Remote-Android-Dev` GitHub repository remains an upstream reference; the operational scripts live in this tooling repository.

## What belongs in the app repository

Keep Kotlin source, Android resources, `AndroidManifest.xml`, Gradle build files, `gradle.properties`, and project documentation under Git. These are the code and environmental configuration that describe the app.

Do not commit `gradlew`, `gradlew.bat`, `gradle/wrapper/`, `local.properties`, `.gradle/`, `build/`, APKs, or AABs. The generated app `.gitignore` excludes these paths. Colab creates the Wrapper in its app checkout immediately before the first Gradle task; it does not push that checkout back to the app repository.

## Create an app locally

Run the generator from this repository:

```bash
./scripts/local/create-android.sh MyApp
```

The generator copies the canonical template, substitutes the app name, package, application ID, and SDK values, and can initialize Git. It does not install Android tools, generate a Wrapper, or build the app.

For an existing app, continue using its current Git repository; no template generation is needed.

## Build in Colab

1. Commit and push source/configuration changes from the local machine.
2. Open `colab/MasterBuild.ipynb` in Colab.
3. In the configuration cell, check `TOOLING_REPO_URL` (pre-filled from this checkout's recorded origin), set `REPO_URL` to the app repository, and optionally set each branch. If either repository is private, configure Git authentication in the Colab runtime before running the clone cells; do not put access tokens in the notebook.
4. Run all cells. MasterBuild checks out tooling, runs `scripts/remote/setup-android-colab.sh`, synchronizes the app, generates the Wrapper in Colab, and runs `assembleDebug`.
5. Download `app-debug.apk` from the notebook prompt.

The project checkout defaults to `/content/android-project`. Synchronization is fast-forward-only; commit or discard any source edits before rerunning. Do not author or merge app changes in Colab.

Use `android-build.sh test`, `lint`, or `check` for those Gradle tasks. `release` builds an APK but does not configure release signing. For ordinary development, use `build` or the default debug build.

## Pinned remote toolchain

The values are maintained once in `scripts/remote/toolchain.env` and used by setup and build scripts:

- JDK 17
- Android SDK platform 37
- Android Build Tools 36.0.0
- Bootstrap Gradle 9.5.0
- Generated project Wrapper: Gradle 9.5.0

The template's Android Gradle Plugin is 9.3.1. Keep its build configuration and the shared Colab pins aligned when changing versions.

## Template availability

The suspected local source directory `/home/fury/Colab-android/Trial1` was readable and has been copied into this repository as the canonical template. The external GitHub repository is reachable, but project creation now uses the checked-in template to avoid network and repository-layout drift.

## Runtime and artifacts

Colab is temporary. Git is the durable source of truth. The notebook downloads the APK directly; copy it to Drive only when you want a separate durable artifact. Never use Drive as the working source checkout.

## Troubleshooting

- **Tooling scripts missing:** verify `TOOLING_REPO_URL` points to this tooling repository and that the scripts are under `scripts/remote/`.
- **Project sync failed:** check `REPO_URL`, `BRANCH`, access credentials, and whether the app repository has `settings.gradle.kts`, a root build file, and an `app/` module.
- **SDK package missing:** check `scripts/remote/toolchain.env` and rerun setup in a fresh Colab runtime.
- **Gradle build failed:** keep the full Gradle output from Colab; the generated Wrapper and `local.properties` exist only in that runtime.
