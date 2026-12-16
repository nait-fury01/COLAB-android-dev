# Remote Android project contract

Use this contract when changing this repository or app projects generated from its template.

## Local responsibility

The local machine is for editing Kotlin source and app environmental/build configuration, reviewing changes, and using Git. App repositories keep source code, resources, manifest, Gradle build files, `gradle.properties`, and documentation.

Do not install or run the Android build toolchain locally as part of this workflow. Do not generate the Gradle Wrapper locally.

## Colab responsibility

Colab performs JDK and Android SDK setup, Wrapper generation, dependency resolution, Gradle execution, compilation, packaging, and APK delivery. `colab/MasterBuild.ipynb` is the normal entry point and invokes the scripts under `scripts/remote/`.

The Wrapper is generated in the Colab app checkout immediately before the build. It and `local.properties`, `.gradle/`, build directories, APKs, and AABs remain untracked and are never pushed to the app repository.

## Canonical template

Use `templates/android-kotlin-compose-template/` as the single starter template. `scripts/local/create-android.sh` copies it and substitutes the supported project values. Do not fetch a second template source or maintain a parallel template generator.

The template excludes Colab notebooks, remote scripts, Android SDK state, Gradle Wrapper files, and generated build output.

## Toolchain pins

`scripts/remote/toolchain.env` is the single source for Colab JDK, SDK platform, Build Tools, and Gradle versions. The template's current build configuration uses AGP 9.3.1 and should be built with the matching Gradle 9.5.0 Wrapper.

## Change rules

- Keep `MasterBuild.ipynb`, `scripts/remote/`, and this contract consistent.
- Keep local and Colab responsibilities separate.
- Do not commit generated Wrapper or build state.
- Do not add another remote build architecture when improving this workflow.
