#!/usr/bin/env bash
#
# android-build.sh
#
# Controlled interface to the Android project's Gradle Wrapper.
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
# Examples:
#   ./android-build.sh debug
#   ./android-build.sh test
#   ./android-build.sh lint
#   ./android-build.sh clean
#   ./android-build.sh gradle :app:assembleDebug --stacktrace
#
# The project-specific ./gradlew is always used.
#

set -Eeuo pipefail

PROJECT_DIR="${ANDROID_PROJECT_DIR:-$PWD/android-project}"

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

Examples:
  $0 debug
  $0 test
  $0 lint
  $0 clean
  $0 gradle :app:assembleDebug --stacktrace
EOF
}

# Load persistent Colab Android environment if available.
if [[ -f "${HOME}/.android-colab-env" ]]; then
    # shellcheck disable=SC1090
    source "${HOME}/.android-colab-env"
fi

# Backwards-compatible SDK variable handling.
# Prefer an explicitly configured SDK location.
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/root/android-sdk}}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT}}"

export ANDROID_SDK_ROOT
export ANDROID_HOME

# Add Android SDK tools to PATH.
export PATH="${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}"

# Validate SDK before attempting any Gradle build.
[[ -d "${ANDROID_SDK_ROOT}" ]] || \
    die "Android SDK not found at ${ANDROID_SDK_ROOT}. Run setup-android-colab.sh first."

[[ -d "${ANDROID_SDK_ROOT}/platforms" ]] || \
    die "Android SDK platforms directory is missing: ${ANDROID_SDK_ROOT}/platforms"

[[ -d "${ANDROID_SDK_ROOT}/build-tools" ]] || \
    die "Android SDK build-tools directory is missing: ${ANDROID_SDK_ROOT}/build-tools"

[[ -d "${PROJECT_DIR}" ]] || \
    die "Android project not found at ${PROJECT_DIR}. Run sync-project.sh first."


cd "${PROJECT_DIR}"

# --- Updated: Automatic Gradle Wrapper Initialization ---
ensure_gradle_wrapper() {
    local wrapper_dir="${PROJECT_DIR}/gradle/wrapper"

    if [[ ! -f "./gradlew" || ! -f "${wrapper_dir}/gradle-wrapper.properties" ]]; then
        info "Gradle Wrapper not found. Initializing Gradle Wrapper (v9.5.0)..."

        # Create directory layout
        mkdir -p "${wrapper_dir}"

        # Generate gradlew (POSIX shell wrapper)
        cat << 'EOF' > ./gradlew
#!/usr/bin/env sh
exec java -jar "$0/../gradle/wrapper/gradle-wrapper.jar" "$@"
EOF
        chmod +x ./gradlew

        # Generate gradlew.bat (Windows CMD wrapper)
        cat << 'EOF' > ./gradlew.bat
@rem Gradle wrapper batch script
@echo off
set DIRNAME=%~dp0
if "%DIRNAME%" == "" set DIRNAME=.
java -jar "%DIRNAME%gradle\wrapper\gradle-wrapper.jar" %*
EOF

        # Generate gradle-wrapper.properties configured for Gradle 9.5.0
        cat << 'EOF' > "${wrapper_dir}/gradle-wrapper.properties"
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-9.5.0-bin.zip
networkTimeout=10000
validateDistributionUrl=true
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF

        # Download gradle-wrapper.jar if missing
        if [[ ! -f "${wrapper_dir}/gradle-wrapper.jar" ]]; then
            info "Downloading gradle-wrapper.jar..."
            curl -sSL -o "${wrapper_dir}/gradle-wrapper.jar" \
                "https://raw.githubusercontent.com/gradle/gradle/v9.5.0/gradle/wrapper/gradle-wrapper.jar" \
                || die "Failed to download gradle-wrapper.jar"
        fi

        success "Gradle Wrapper files successfully created."
    fi
}

# Ensure wrapper exists prior to running validation checks
ensure_gradle_wrapper
# -----------------------------------------------------

[[ -f "./gradlew" ]] || \
    die "Project does not contain ./gradlew."

chmod +x ./gradlew


# Ensure Gradle has a project-local SDK location as a reliable fallback.
LOCAL_PROPERTIES="${PROJECT_DIR}/local.properties"

if [[ ! -f "${LOCAL_PROPERTIES}" ]]; then
    info "Creating local.properties with Android SDK location."
    printf 'sdk.dir=%s\n' "${ANDROID_SDK_ROOT}" > "${LOCAL_PROPERTIES}"
else
    # Update sdk.dir if the file exists but does not match the current SDK.
    if ! grep -q "^sdk.dir=${ANDROID_SDK_ROOT}$" "${LOCAL_PROPERTIES}" 2>/dev/null; then
        info "Updating Android SDK location in local.properties."
        grep -v '^sdk.dir=' "${LOCAL_PROPERTIES}" > "${LOCAL_PROPERTIES}.tmp" || true
        printf 'sdk.dir=%s\n' "${ANDROID_SDK_ROOT}" >> "${LOCAL_PROPERTIES}.tmp"
        mv "${LOCAL_PROPERTIES}.tmp" "${LOCAL_PROPERTIES}"
    fi
fi

info "Android SDK: ${ANDROID_SDK_ROOT}"
info "ANDROID_HOME: ${ANDROID_HOME}"

run_gradle() {
    info "Running: ./gradlew $*"
    echo
    ./gradlew "$@"
}

verify_environment() {
    echo "============================================================"
    echo " Android build environment"
    echo "============================================================"

    echo
    echo "Project:"
    echo "  PROJECT_DIR=${PROJECT_DIR}"

    echo
    echo "Android SDK:"
    echo "  ANDROID_HOME=${ANDROID_HOME:-<unset>}"
    echo "  ANDROID_SDK_ROOT=${ANDROID_SDK_ROOT:-<unset>}"
    echo "  SDK directory exists: $([[ -d "${ANDROID_SDK_ROOT:-}" ]] && echo yes || echo no)"

    if [[ -f "${PROJECT_DIR}/local.properties" ]]; then
        echo
        echo "local.properties:"
        cat "${PROJECT_DIR}/local.properties"
    else
        warn "local.properties does not exist."
    fi

    echo
    if command -v java >/dev/null 2>&1; then
        echo "Java:"
        java -version
    else
        warn "java is not available."
    fi

    echo
    if command -v sdkmanager >/dev/null 2>&1; then
        echo "SDK Manager:"
        sdkmanager --version
    else
        warn "sdkmanager is not available."
    fi

    echo
    if command -v adb >/dev/null 2>&1; then
        echo "ADB:"
        adb version
    else
        warn "adb is not available."
    fi

    echo
    echo "Installed SDK platforms:"
    ls "${ANDROID_SDK_ROOT}/platforms" 2>/dev/null || warn "No SDK platforms found."

    echo
    echo "Installed build tools:"
    ls "${ANDROID_SDK_ROOT}/build-tools" 2>/dev/null || warn "No build tools found."

    echo
    echo "Project Gradle Wrapper:"
    ./gradlew --version

    echo
    echo "============================================================"
}

COMMAND="${1:-}"

case "${COMMAND}" in
    "")
        usage
        exit 2
        ;;

    build|debug)
        run_gradle assembleDebug
        ;;

    release)
        run_gradle assembleRelease
        ;;

    test)
        run_gradle test
        ;;

    lint)
        run_gradle lint
        ;;

    check)
        run_gradle check
        ;;

    clean)
        run_gradle clean
        ;;

    tasks)
        run_gradle tasks
        ;;

    deps)
        run_gradle dependencies
        ;;

    verify)
        verify_environment
        ;;

    gradle)
        shift
        [[ $# -gt 0 ]] || die "gradle command requires at least one Gradle task/argument."
        run_gradle "$@"
        ;;

    -h|--help|help)
        usage
        ;;

    *)
        die "Unknown command '${COMMAND}'. Run '$0 --help'."
        ;;
esac

echo
success "Gradle command completed successfully."

# Give the user the most useful artifact location after builds.
case "${COMMAND}" in
    build|debug)
        APK_PATH="${PROJECT_DIR}/app/build/outputs/apk/debug/app-debug.apk"
        if [[ -f "${APK_PATH}" ]]; then
            echo
            success "Debug APK:"
            echo "  ${APK_PATH}"
            echo
            echo "To download it from Colab, use the Colab file browser or:"
            echo "  python/Colab download mechanism for this path"
        fi
        ;;

    release)
        echo
        info "Release artifacts:"
        find "${PROJECT_DIR}/app/build/outputs" \
            -maxdepth 3 \
            -type f \
            2>/dev/null || true
        ;;
esac
