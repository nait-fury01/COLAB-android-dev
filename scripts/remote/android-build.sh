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

set -Eeuo pipefail

PROJECT_DIR="${ANDROID_PROJECT_DIR:-$PWD}"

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

# Backwards-compatible SDK & Gradle variable handling.
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/root/android-sdk}}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT}}"
GRADLE_HOME="${GRADLE_HOME:-/root/.android-colab/gradle-8.4}"

export ANDROID_SDK_ROOT
export ANDROID_HOME
export GRADLE_HOME

# Add Android SDK and installed Gradle tools to PATH.
export PATH="${GRADLE_HOME}/bin:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}"

# Validate SDK before attempting any Gradle build.
[[ -d "${ANDROID_SDK_ROOT}" ]] || \
    die "Android SDK not found at ${ANDROID_SDK_ROOT}. Run setup-android-colab.sh first."

[[ -d "${ANDROID_SDK_ROOT}/platforms" ]] || \
    die "Android SDK platforms directory is missing: ${ANDROID_SDK_ROOT}/platforms"

[[ -d "${ANDROID_SDK_ROOT}/build-tools" ]] || \
    die "Android SDK build-tools directory is missing: ${ANDROID_SDK_ROOT}/build-tools"

[[ -d "${PROJECT_DIR}" ]] || \
    die "Android project not found at ${PROJECT_DIR}."

cd "${PROJECT_DIR}"

# --- Check and Regenerate Gradle Wrapper Files ---
ensure_gradle_wrapper() {
    local wrapper_dir="${PROJECT_DIR}/gradle/wrapper"
    local wrapper_jar="${wrapper_dir}/gradle-wrapper.jar"
    local wrapper_props="${wrapper_dir}/gradle-wrapper.properties"

    # Check for missing wrapper script, configuration, or wrapper JAR binary
    if [[ ! -f "./gradlew" || ! -f "${wrapper_props}" || ! -f "${wrapper_jar}" ]]; then
        info "Gradle wrapper files missing. Regenerating wrapper using installed Gradle..."

        if command -v gradle >/dev/null 2>&1; then
            # Generate complete wrapper using installed Gradle 8.4
            gradle wrapper --gradle-version 8.4
        else
            info "Global gradle command not found. Bootstrapping wrapper manually from GRADLE_HOME..."
            mkdir -p "${wrapper_dir}"

            # Copy wrapper jar from pre-installed Gradle location
            if [[ -f "${GRADLE_HOME}/lib/plugins/gradle-wrapper-8.4.jar" ]]; then
                cp "${GRADLE_HOME}/lib/plugins/gradle-wrapper-8.4.jar" "${wrapper_jar}"
            elif [[ -f "${GRADLE_HOME}/lib/gradle-wrapper-8.4.jar" ]]; then
                cp "${GRADLE_HOME}/lib/gradle-wrapper-8.4.jar" "${wrapper_jar}"
            else
                # Fallback to general search inside GRADLE_HOME
                local found_jar
                found_jar=$(find "${GRADLE_HOME}" -name "gradle-wrapper-*.jar" | head -n 1)
                if [[ -n "${found_jar}" ]]; then
                    cp "${found_jar}" "${wrapper_jar}"
                else
                    die "Unable to find gradle-wrapper.jar in ${GRADLE_HOME}"
                fi
            fi

            # Generate POSIX gradlew
            cat << 'EOF' > ./gradlew
#!/usr/bin/env sh
DIRNAME=""
if [ -d "$NAVX_DIR" ]; then
    DIRNAME="$NAVX_DIR"
else
    DIRNAME="$(cd "$(dirname "$0")" && pwd)"
fi
exec java -jar "$DIRNAME/gradle/wrapper/gradle-wrapper.jar" "$@"
EOF

            # Generate Windows gradlew.bat
            cat << 'EOF' > ./gradlew.bat
@rem Gradle wrapper batch script
@echo off
set DIRNAME=%~dp0
if "%DIRNAME%" == "" set DIRNAME=.
java -jar "%DIRNAME%gradle\wrapper\gradle-wrapper.jar" %*
EOF

            # Generate gradle-wrapper.properties
            cat << 'EOF' > "${wrapper_props}"
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.4-bin.zip
networkTimeout=10000
validateDistributionUrl=true
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF
        fi

        chmod +x ./gradlew
        success "Gradle Wrapper successfully created/updated."
    fi
}

ensure_gradle_wrapper
# --------------------------------------------------

chmod +x ./gradlew

# Ensure Gradle has a project-local SDK location as a fallback.
LOCAL_PROPERTIES="${PROJECT_DIR}/local.properties"

if [[ ! -f "${LOCAL_PROPERTIES}" ]]; then
    info "Creating local.properties with Android SDK location."
    printf 'sdk.dir=%s\n' "${ANDROID_SDK_ROOT}" > "${LOCAL_PROPERTIES}"
else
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
