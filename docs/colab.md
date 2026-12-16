# Colab quick reference

Use [`MasterBuild.ipynb`](../colab/MasterBuild.ipynb) as the single end-to-end entry point. It checks out the tooling and app repositories, provisions the pinned Android environment, generates the Gradle Wrapper remotely, builds the app, and offers the APK for download.

The setup, sync, and build notebooks are component notebooks. They delegate to the same scripts under `scripts/remote/`; they do not define separate toolchain versions.

For repository roles, local/remote ownership, the pinned toolchain, and troubleshooting, read [Remote Android build workflow](REMOTE_ANDROID_COLAB_DOCUMENTATION.md).
