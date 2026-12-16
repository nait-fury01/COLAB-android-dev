#!/usr/bin/env bash
#
# android-build.sh
#
# Controlled interface to the Android project's Gradle Wrapper using Gradle 9.5.0.
#
# Usage:
#   ./android-build.sh <command>
#
# Commands:
#   build       Run assembleDebug
#   debug       Run assembleDebug
#   release     Run assembleRelease
#   test        Run JVM unit tests
#   lint        Run Android lint
#   check       Run Gradle check
#   clean       Remove generated build output
#   tasks       Show available Gradle tasks
#   deps        Show dependency information
#   verify      Verify Java/SDK/Gradle environment
#
# Advanced:
#   ./android-build.sh gradle <task> [args...]
#

set -Eeuo pipefail

PROJECT_DIR="${ANDROID_PROJECT_DIR:-${PROJECT_DIR:-$PWD/android-project}}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=toolchain.env
source "${SCRIPT_DIR}/toolchain.env"

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[ OK ]${NC} $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
die()     { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage:
  $0 <command>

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
EOF
}

# Load Colab environment if available
if [[ -f "${HOME}/.android-colab-env" ]]; then
    # shellcheck disable=SC1090
    source "${HOME}/.android-colab-env"
fi

ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/root/android-sdk}}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT}}"
GRADLE_HOME="${GRADLE_HOME:-$HOME/.android-colab/gradle-${GRADLE_VERSION}}"

export ANDROID_SDK_ROOT
export ANDROID_HOME
export GRADLE_HOME
export PATH="${GRADLE_HOME}/bin:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}"

[[ -d "${ANDROID_SDK_ROOT}" ]] || die "Android SDK not found. Run setup-android-colab.sh first."
[[ -d "${PROJECT_DIR}" ]] || die "Android project directory not found at ${PROJECT_DIR}."

cd "${PROJECT_DIR}"

if [[ ! -f "settings.gradle" && ! -f "settings.gradle.kts" ]]; then
    die "No settings.gradle(.kts) found in project directory: ${PROJECT_DIR}"
fi

# Generate the project Wrapper in Colab using the shared toolchain pin.
ensure_gradle_wrapper() {
    local wrapper_jar="${PROJECT_DIR}/gradle/wrapper/gradle-wrapper.jar"
    local wrapper_props="${PROJECT_DIR}/gradle/wrapper/gradle-wrapper.properties"
    local wrapper_version_matches=false

    if [[ -f "${wrapper_props}" ]] && \
       grep -Fq "gradle-${GRADLE_VERSION}-bin.zip" "${wrapper_props}"; then
        wrapper_version_matches=true
    fi

    if [[ ! -f "./gradlew" || ! -f "${wrapper_props}" || ! -f "${wrapper_jar}" || \
          "${wrapper_version_matches}" != true ]]; then
        info "Gradle wrapper files missing or invalid. Generating them in the Colab checkout..."

        if command -v gradle >/dev/null 2>&1; then
            gradle wrapper --gradle-version="${GRADLE_VERSION}" --distribution-type=bin
        else
            die "System Gradle binary not found in PATH. Run setup-android-colab.sh first."
        fi

        chmod +x ./gradlew
        success "Gradle Wrapper generated for version ${GRADLE_VERSION}."
    fi

    [[ -f "./gradlew" && -f "${wrapper_props}" && -f "${wrapper_jar}" ]] || \
        die "Gradle did not generate all required Wrapper files."
}

ensure_gradle_wrapper
chmod +x ./gradlew

# Write the Colab SDK path. This file is ignored by the app repository.
LOCAL_PROPERTIES="${PROJECT_DIR}/local.properties"
printf 'sdk.dir=%s\n' "${ANDROID_SDK_ROOT}" > "${LOCAL_PROPERTIES}"

info "Android SDK: ${ANDROID_SDK_ROOT}"
info "ANDROID_HOME: ${ANDROID_HOME}"

COMMAND="${1:-build}"

case "${COMMAND}" in
    build|debug)
        ./gradlew assembleDebug
        ;;
    release)
        ./gradlew assembleRelease
        ;;
    test)
        ./gradlew test
        ;;
    lint)
        ./gradlew lint
        ;;
    check)
        ./gradlew check
        ;;
    deps)
        ./gradlew dependencies
        ;;
    clean)
        ./gradlew clean
        ;;
    tasks)
        ./gradlew tasks
        ;;
    verify)
        ./gradlew --version
        ;;
    gradle)
        shift
        ./gradlew "$@"
        ;;
    *)
        usage
        exit 2
        ;;
esac

echo
success "Gradle command completed successfully."
