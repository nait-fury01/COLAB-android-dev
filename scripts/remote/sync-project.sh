#!/usr/bin/env bash
#
# sync-project.sh
#
# Synchronize an Android project repository into the current Colab workspace.
#
# Usage:
#   ./sync-project.sh <REPOSITORY_URL>
#   ./sync-project.sh <REPOSITORY_URL> [BRANCH]
#
# Examples:
#   ./sync-project.sh https://github.com/user/cam-service.git
#   ./sync-project.sh https://github.com/user/cam-service.git main
#
# The repository is cloned into ./android-project by default.
# If it already exists, the script verifies that it is a Git repository,
# fetches the requested branch, and fast-forwards it.
#
# The script intentionally does NOT require a Gradle Wrapper. Colab generates
# it in the synchronized checkout immediately before the first Gradle task.
# Build state and artifacts stay in the disposable Colab workspace.
#

set -Eeuo pipefail

PROJECT_DIR="${ANDROID_PROJECT_DIR:-$PWD/android-project}"
REPO_URL="${1:-}"
BRANCH="${2:-}"

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()    { echo -e "${BLUE}[INFO]${NC} $*"; }
success() { echo -e "${GREEN}[ OK ]${NC} $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $*"; }
die()     { echo -e "${RED}[ERROR]${NC} $*" >&2; exit 1; }

command -v git >/dev/null 2>&1 || die "git is not installed. Run setup-android-colab.sh first."

[[ -n "${REPO_URL}" ]] || {
    echo "Usage: $0 <REPOSITORY_URL> [BRANCH]"
    exit 2
}

# Load the environment created by setup-android-colab.sh when available.
if [[ -f "${HOME}/.android-colab-env" ]]; then
    # shellcheck disable=SC1090
    source "${HOME}/.android-colab-env"
fi

mkdir -p "$(dirname "${PROJECT_DIR}")"

if [[ -e "${PROJECT_DIR}" && ! -d "${PROJECT_DIR}/.git" ]]; then
    die "Target exists but is not a Git repository: ${PROJECT_DIR}"
fi

if [[ ! -d "${PROJECT_DIR}/.git" ]]; then
    info "Cloning repository..."
    if [[ -n "${BRANCH}" ]]; then
        git clone --branch "${BRANCH}" --single-branch "${REPO_URL}" "${PROJECT_DIR}"
    else
        git clone "${REPO_URL}" "${PROJECT_DIR}"
    fi
else
    info "Existing repository found: ${PROJECT_DIR}"

    cd "${PROJECT_DIR}"

    CURRENT_REMOTE="$(git remote get-url origin 2>/dev/null || true)"
    [[ "${CURRENT_REMOTE}" == "${REPO_URL}" ]] || \
        die "Existing repository origin does not match requested URL.
Current:  ${CURRENT_REMOTE}
Requested: ${REPO_URL}"

    if [[ -n "${BRANCH}" ]]; then
        CURRENT_BRANCH="$(git branch --show-current)"

        if [[ "${CURRENT_BRANCH}" != "${BRANCH}" ]]; then
            info "Switching from '${CURRENT_BRANCH}' to '${BRANCH}'..."
            git fetch origin "${BRANCH}"
            git checkout "${BRANCH}"
        fi

        git fetch origin "${BRANCH}"
        git merge --ff-only "origin/${BRANCH}"
    else
        CURRENT_BRANCH="$(git branch --show-current)"

        [[ -n "${CURRENT_BRANCH}" ]] || \
            die "Repository is in detached HEAD state. Specify a branch explicitly."

        info "Pulling latest '${CURRENT_BRANCH}'..."
        git fetch origin "${CURRENT_BRANCH}"
        git merge --ff-only "origin/${CURRENT_BRANCH}"
    fi
fi

cd "${PROJECT_DIR}"

# Verify project source/configuration while allowing the wrapper to be absent.
[[ -f "./settings.gradle" || -f "./settings.gradle.kts" ]] || \
    die "No settings.gradle(.kts) found in the synchronized project."
[[ -f "./build.gradle" || -f "./build.gradle.kts" ]] || \
    die "No root build.gradle(.kts) found in the synchronized project."
[[ -d "./app" ]] || die "No ./app module found in the synchronized project."

TRACKED_WRAPPER_FILES="$(git ls-files -- gradlew gradlew.bat gradle/wrapper)"
[[ -z "${TRACKED_WRAPPER_FILES}" ]] || \
    die "The app repository tracks Gradle Wrapper files. Remove them from the local app repository; Colab generates the Wrapper remotely."

if [[ ! -f "./gradlew" ]]; then
    info "Gradle Wrapper is absent as expected; android-build.sh will generate it in Colab."
fi

echo
echo "============================================================"
echo " Project synchronized"
echo "============================================================"
echo "Location : ${PROJECT_DIR}"
echo "Branch   : $(git branch --show-current)"
echo "Commit   : $(git rev-parse --short HEAD)"
echo "Remote   : $(git remote get-url origin)"
echo "============================================================"
echo

info "Working tree:"
git status --short --branch

echo
info "Project source is ready for the Colab build stage."
