# Workflow overview

The local machine owns Kotlin source, app configuration, and Git. Colab owns the Android SDK/JDK setup, remote Gradle Wrapper generation, compilation, packaging, and APK delivery.

```text
Local app source/config -> Git -> Colab MasterBuild -> APK download
```

The Wrapper is generated in the Colab checkout and ignored by Git. The full runbook is [Remote Android build workflow](REMOTE_ANDROID_COLAB_DOCUMENTATION.md).
