# Remote Android Dev on Colab

This repository contains the local app template and the tooling that builds Android projects on Google Colab.

## Ownership

- Local work: Kotlin source and app configuration committed to the Android app's Git repository.
- Colab work: JDK and Android SDK setup, Gradle Wrapper generation, dependency resolution, compilation, packaging, and APK delivery.
- The Gradle Wrapper, `local.properties`, Gradle caches, build directories, and APKs are generated in Colab and are not committed.

The canonical starter template is [`templates/android-kotlin-compose-template`](templates/android-kotlin-compose-template). Create a project with:

```bash
./scripts/local/create-android.sh MyApp
```

Edit and push the generated app project, then open [`colab/MasterBuild.ipynb`](colab/MasterBuild.ipynb), set the tooling and app repository URLs, and run all cells. The notebook downloads the debug APK when the build succeeds.

See [the Colab workflow guide](docs/REMOTE_ANDROID_COLAB_DOCUMENTATION.md) for toolchain pins and troubleshooting.
