#!/usr/bin/env bash
# Provision the disposable Colab runtime for this repository's Android template.
# The app's Gradle Wrapper is generated later by android-build.sh inside Colab.

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=toolchain.env
source "${SCRIPT_DIR}/toolchain.env"
JAVA_HOME="${JAVA_HOME_TARGET}"

ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/android-sdk}"
ANDROID_CMDLINE_TOOLS_VERSION="15859902"
ANDROID_CMDLINE_TOOLS_URL="https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip"
GRADLE_URL="https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip"

INSTALL_ROOT="${HOME}/.android-colab"
GRADLE_HOME="${INSTALL_ROOT}/gradle-${GRADLE_VERSION}"
ENV_FILE="${HOME}/.android-colab-env"
TMP_DIR="${INSTALL_ROOT}/downloads"

info() { printf '[INFO] %s\n' "$*"; }
success() { printf '[ OK ] %s\n' "$*"; }
die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

cleanup() { rm -rf "${TMP_DIR}"; }
trap cleanup EXIT

mkdir -p "${INSTALL_ROOT}" "${TMP_DIR}"

info "Installing OpenJDK 17 and required utilities..."
sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
    "${JAVA_PACKAGE}" curl unzip zip git wget ca-certificates
[[ -x "${JAVA_HOME}/bin/java" ]] || die "OpenJDK 17 was not found at ${JAVA_HOME}."
export JAVA_HOME
export PATH="${JAVA_HOME}/bin:${PATH}"

info "Installing Android command-line tools..."
CMDLINE_DIR="${ANDROID_SDK_ROOT}/cmdline-tools/latest"
mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools"
if [[ ! -x "${CMDLINE_DIR}/bin/sdkmanager" ]]; then
    CMDLINE_ZIP="${TMP_DIR}/commandlinetools.zip"
    mkdir -p "${TMP_DIR}/cmdline-extracted"
    curl -fL --retry 3 --retry-delay 2 "${ANDROID_CMDLINE_TOOLS_URL}" -o "${CMDLINE_ZIP}"
    unzip -q "${CMDLINE_ZIP}" -d "${TMP_DIR}/cmdline-extracted"
    [[ -d "${TMP_DIR}/cmdline-extracted/cmdline-tools" ]] || \
        die "Unexpected Android command-line tools archive layout."
    mkdir -p "${CMDLINE_DIR}"
    cp -a "${TMP_DIR}/cmdline-extracted/cmdline-tools/." "${CMDLINE_DIR}/"
fi

export ANDROID_HOME="${ANDROID_SDK_ROOT}"
export ANDROID_SDK_ROOT
export PATH="${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}"

info "Accepting Android SDK licenses..."
set +o pipefail
yes | sdkmanager --licenses >/dev/null 2>&1 || true
set -o pipefail

info "Installing platform tools, Android API 37.0, and Build Tools 36.0.0..."
sdkmanager "platform-tools" "platforms;${ANDROID_PLATFORM}" "build-tools;${ANDROID_BUILD_TOOLS}"

info "Installing bootstrap Gradle ${GRADLE_VERSION}..."
if [[ ! -x "${GRADLE_HOME}/bin/gradle" ]]; then
    GRADLE_ZIP="${TMP_DIR}/gradle-${GRADLE_VERSION}-bin.zip"
    curl -fL --retry 3 --retry-delay 2 "${GRADLE_URL}" -o "${GRADLE_ZIP}"
    unzip -q "${GRADLE_ZIP}" -d "${INSTALL_ROOT}"
fi
export GRADLE_HOME
export PATH="${GRADLE_HOME}/bin:${PATH}"

cat > "${ENV_FILE}" <<EOF
export JAVA_HOME="${JAVA_HOME}"
export ANDROID_HOME="${ANDROID_SDK_ROOT}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT}"
export GRADLE_HOME="${GRADLE_HOME}"
export PATH="\${JAVA_HOME}/bin:\${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:\${ANDROID_SDK_ROOT}/platform-tools:\${GRADLE_HOME}/bin:\${PATH}"
EOF

success "Colab Android environment is ready."
java -version
gradle --version
sdkmanager --list_installed | sed -n '1,80p'
printf '\nThe project Gradle Wrapper will be generated in the Colab checkout during the build.\n'
