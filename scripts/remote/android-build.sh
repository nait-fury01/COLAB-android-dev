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

# Default to the cloned project path if ANDROID_PROJECT_DIR is not set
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
EOF
}

# Load persistent Colab Android environment if available.
if [[ -f "${HOME}/.android-colab-env" ]]; then
    # shellcheck disable=SC1090
    source "${HOME}/.android-colab-env"
fi

ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/root/android-sdk}}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT}}"
GRADLE_HOME="${GRADLE_HOME:-/root/.android-colab/gradle-8.4}"

export ANDROID_SDK_ROOT
export ANDROID_HOME
export GRADLE_HOME

export PATH="${GRADLE_HOME}/bin:${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin:${ANDROID_SDK_ROOT}/platform-tools:${PATH}"

# Validate SDK and Project directory locations
[[ -d "${ANDROID_SDK_ROOT}" ]] || \
    die "Android SDK not found at ${ANDROID_SDK_ROOT}. Run setup-android-colab.sh first."

[[ -d "${PROJECT_DIR}" ]] || \
    die "Android project not found at ${PROJECT_DIR}. Run sync-project.sh first."

cd "${PROJECT_DIR}"

# --- Check for Gradle build configuration ---
if [[ ! -f "settings.gradle" && ! -f "settings.gradle.kts" ]]; then
    die "No settings.gradle(.kts) found in project directory: ${PROJECT_DIR}"
fi

# --- Check and Regenerate Gradle Wrapper Files ---
ensure_gradle_wrapper() {
    local wrapper_dir="${PROJECT_DIR}/gradle/wrapper"
    local wrapper_jar="${wrapper_dir}/gradle-wrapper.jar"
    local wrapper_props="${wrapper_dir}/gradle-wrapper.properties"

    if [[ ! -f "./gradlew" || ! -f "${wrapper_props}" || ! -f "${wrapper_jar}" ]]; then
        info "Gradle wrapper files missing. Generating wrapper files..."
        mkdir -p "${wrapper_dir}"

        # 1. Locate and copy the installed gradle-wrapper.jar binary from GRADLE_HOME
        local found_jar=""
        if [[ -f "${GRADLE_HOME}/lib/plugins/gradle-wrapper-8.4.jar" ]]; then
            found_jar="${GRADLE_HOME}/lib/plugins/gradle-wrapper-8.4.jar"
        elif [[ -f "${GRADLE_HOME}/lib/gradle-wrapper-8.4.jar" ]]; then
            found_jar="${GRADLE_HOME}/lib/gradle-wrapper-8.4.jar"
        else
            found_jar=$(find "${GRADLE_HOME}" -name "gradle-wrapper-*.jar" 2>/dev/null | head -n 1)
        fi

        if [[ -n "${found_jar}" && -f "${found_jar}" ]]; then
            cp "${found_jar}" "${wrapper_jar}"
        else
            info "Local wrapper JAR not found in ${GRADLE_HOME}. Downloading binary..."
            curl -sSL -o "${wrapper_jar}" \
                "https://raw.githubusercontent.com/gradle/gradle/v8.4.0/gradle/wrapper/gradle-wrapper.jar" \
                || die "Failed to acquire gradle-wrapper.jar"
        fi

        # 2. Recreate POSIX shell wrapper with precise relative resolution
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

        # 3. Recreate Windows CMD wrapper
        cat << 'EOF' > ./gradlew.bat
@rem Gradle wrapper batch script
@echo off
set DIRNAME=%~dp0
if "%DIRNAME%" == "" set DIRNAME=.
java -jar "%DIRNAME%gradle\wrapper\gradle-wrapper.jar" %*
EOF

        # 4. Write distribution settings properties file
        cat << 'EOF' > "${wrapper_props}"
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.4-bin.zip
networkTimeout=10000
validateDistributionUrl=true
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EOF

        chmod +x ./gradlew
        success "Gradle Wrapper successfully created/updated."
    fi
}

ensure_gradle_wrapper

chmod +x ./gradlew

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
