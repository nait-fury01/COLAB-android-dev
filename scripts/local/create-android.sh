#!/usr/bin/env bash

set -euo pipefail

# ============================================================================
# Remote Android Dev - Kotlin + Compose Project Generator
# ============================================================================
#
# Creates a new Android project from the canonical template stored in:
#   https://github.com/nait-furry/Remote-Android-Dev
#
# Current template:
#   android-kotlin-compose-template/
#
# Responsibilities:
#   - validate project input
#   - fetch the canonical template
#   - collect configuration
#   - confirm configuration
#   - transform the template
#   - initialize/configure Git
#
# Deliberately does NOT:
#   - build the Android project
#   - install Android/JDK/Gradle tooling
#   - generate the Gradle wrapper
#   - interact with the remote notebooks
#   - push to the Git remote
# ============================================================================

readonly TEMPLATE_REPO="https://github.com/nait-furry/Remote-Android-Dev.git"
readonly TEMPLATE_DIR_NAME="android-kotlin-compose-template"
readonly TEMP_PREFIX="remote-android-dev-template"

cleanup() {
    if [[ -n "${WORK_DIR:-}" && -d "${WORK_DIR:-}" ]]; then
        rm -rf "$WORK_DIR"
    fi
}
trap cleanup EXIT

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

info() {
    printf '%s\n' "$*"
}

require_command() {
    command -v "$1" >/dev/null 2>&1 ||
        die "Required command '$1' was not found."
}

trim() {
    local value="$1"
    # Remove leading whitespace.
    value="${value#"${value%%[![:space:]]*}"}"
    # Remove trailing whitespace.
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "$value"
}

# Escape a value for insertion into a double-quoted Kotlin string.
escape_kotlin_string() {
    local value="$1"
    value="${value//\\/\\\\}"
    value="${value//\"/\\\"}"
    value="${value//$'\n'/\\n}"
    value="${value//$'\r'/\\r}"
    value="${value//$'\t'/\\t}"
    printf '%s' "$value"
}

# Escape a value for insertion into XML text.
escape_xml_text() {
    local value="$1"
    value="${value//&/&amp;}"
    value="${value//</&lt;}"
    value="${value//>/&gt;}"
    value="${value//\"/&quot;}"
    value="${value//\'/&apos;}"
    value="${value//$'\n'/&#10;}"
    value="${value//$'\r'/&#13;}"
    printf '%s' "$value"
}

# Convert an application name to a reasonable package identifier candidate.
derive_package_name() {
    local value="$1"

    # Lowercase.
    value="${value,,}"

    # Replace every run of non-alphanumeric characters with a dot.
    value="$(printf '%s' "$value" | sed -E 's/[^a-z0-9]+/./g')"

    # Remove leading/trailing dots and collapse repeated dots.
    value="$(printf '%s' "$value" | sed -E 's/^\.+//; s/\.+$//; s/\.+/./g')"

    [[ -n "$value" ]] || die "Could not derive a package name from the application name."

    # Prefix a component if the first component begins with a digit.
    if [[ "$value" =~ ^[0-9] ]]; then
        value="app.$value"
    fi

    # Use the user's project namespace as the stable default root.
    printf 'com.example.%s' "$value"
}

validate_application_name() {
    local value="$1"

    [[ -n "$value" ]] || return 1
    [[ "$value" != *$'\n'* ]] || return 1
    [[ "$value" != *$'\r'* ]] || return 1

    return 0
}

validate_package_name() {
    local value="$1"

    # Java/Kotlin package syntax suitable for an Android namespace/application ID.
    [[ "$value" =~ ^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)+$ ]]
}

validate_sdk() {
    [[ "$1" =~ ^[0-9]+$ ]] && (( "$1" >= 1 ))
}

validate_url() {
    local value="$1"

    # This is deliberately lightweight. Git itself performs the authoritative
    # remote validation when the user later pushes.
    [[ "$value" =~ ^(https?|ssh|git):// ]] ||
    [[ "$value" =~ ^git@[^:]+:.+ ]]
}

replace_placeholder() {
    local file="$1"
    local placeholder="$2"
    local replacement="$3"

    python3 - "$file" "$placeholder" "$replacement" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
placeholder = sys.argv[2]
replacement = sys.argv[3]

text = path.read_text(encoding="utf-8")
text = text.replace(placeholder, replacement)
path.write_text(text, encoding="utf-8")
PY
}

assert_no_placeholders() {
    local project_dir="$1"

    if grep -R -n --exclude-dir=.git \
        -E '\{\{[A-Za-z0-9_]+\}\}' "$project_dir" >/tmp/create_android_remaining_placeholders.$$ 2>/dev/null; then
        cat /tmp/create_android_remaining_placeholders.$$ >&2
        rm -f /tmp/create_android_remaining_placeholders.$$
        die "Template placeholders remain after generation."
    fi

    rm -f /tmp/create_android_remaining_placeholders.$$
}

copy_template() {
    local template_dir="$1"
    local destination="$2"

    mkdir -p "$destination"

    # Copy contents, not the template repository's .git directory.
    cp -a "$template_dir"/. "$destination"/

    rm -rf "$destination/.git"
}

rename_package_directory() {
    local project_dir="$1"
    local package_path="$2"

    local package_root="$project_dir/app/src/main/java"
    local placeholder_dir="$package_root/{{PACKAGE_PATH}}"
    local target_dir="$package_root/$package_path"

    [[ -d "$placeholder_dir" ]] ||
        die "Expected package template directory was not found: $placeholder_dir"

    mkdir -p "$(dirname "$target_dir")"
    mv "$placeholder_dir" "$target_dir"
}

printf '%s\n' "=========================================="
printf '%s\n' " Remote Android Dev Project Generator"
printf '%s\n' " Kotlin + Jetpack Compose"
printf '%s\n' "=========================================="
printf '\n'

require_command git
require_command python3
require_command sed
require_command grep
require_command cp
require_command mv

# ---------------------------------------------------------------------------
# 1. Project name / destination
# ---------------------------------------------------------------------------

if [[ $# -gt 1 ]]; then
    die "Usage: $0 [project-directory]"
fi

if [[ $# -eq 1 ]]; then
    PROJECT_DIR_INPUT="$1"
    DEFAULT_PROJECT_NAME="$(basename -- "$PROJECT_DIR_INPUT")"
    printf 'Project directory [%s]: ' "$PROJECT_DIR_INPUT"
    read -r PROJECT_DIR
    PROJECT_DIR="${PROJECT_DIR:-$PROJECT_DIR_INPUT}"
    APPLICATION_NAME_DEFAULT="$DEFAULT_PROJECT_NAME"
else
    printf 'Project name: '
    read -r APPLICATION_NAME

    validate_application_name "$APPLICATION_NAME" ||
        die "Application name cannot be empty or contain newline characters."

    PROJECT_DIR="$APPLICATION_NAME"
    APPLICATION_NAME_DEFAULT="$APPLICATION_NAME"

    printf 'Project directory [%s]: ' "$PROJECT_DIR"
    read -r PROJECT_DIR_INPUT
    PROJECT_DIR="${PROJECT_DIR_INPUT:-$PROJECT_DIR}"
fi

# Resolve relative destination against the current working directory.
if [[ "$PROJECT_DIR" != /* ]]; then
    PROJECT_DIR="$PWD/$PROJECT_DIR"
fi

if [[ -e "$PROJECT_DIR" ]]; then
    die "Destination already exists: $PROJECT_DIR"
fi

# If an argument was supplied, still ask for the human-readable app name.
if [[ $# -eq 1 ]]; then
    printf 'Application name [%s]: ' "$APPLICATION_NAME_DEFAULT"
    read -r APPLICATION_NAME
    APPLICATION_NAME="${APPLICATION_NAME:-$APPLICATION_NAME_DEFAULT}"

    validate_application_name "$APPLICATION_NAME" ||
        die "Application name cannot be empty or contain newline characters."
fi

# ---------------------------------------------------------------------------
# 2. Configuration
# ---------------------------------------------------------------------------

DEFAULT_PACKAGE_NAME="$(derive_package_name "$APPLICATION_NAME")"

printf 'Package/Application ID [%s]: ' "$DEFAULT_PACKAGE_NAME"
read -r PACKAGE_NAME
PACKAGE_NAME="${PACKAGE_NAME:-$DEFAULT_PACKAGE_NAME}"

validate_package_name "$PACKAGE_NAME" ||
    die "Invalid package/application ID: $PACKAGE_NAME"

APPLICATION_ID="$PACKAGE_NAME"
PACKAGE_PATH="${PACKAGE_NAME//./\/}"

printf 'Minimum SDK [23]: '
read -r MIN_SDK
MIN_SDK="${MIN_SDK:-23}"

printf 'Target SDK [37]: '
read -r TARGET_SDK
TARGET_SDK="${TARGET_SDK:-37}"

printf 'Compile SDK [37]: '
read -r COMPILE_SDK
COMPILE_SDK="${COMPILE_SDK:-37}"

validate_sdk "$MIN_SDK" ||
    die "Minimum SDK must be a positive integer."

validate_sdk "$TARGET_SDK" ||
    die "Target SDK must be a positive integer."

validate_sdk "$COMPILE_SDK" ||
    die "Compile SDK must be a positive integer."

(( MIN_SDK <= TARGET_SDK )) ||
    die "Minimum SDK must be less than or equal to Target SDK."

(( TARGET_SDK <= COMPILE_SDK )) ||
    die "Target SDK must be less than or equal to Compile SDK."

printf 'Initialize Git? [Y/n]: '
read -r INIT_GIT
INIT_GIT="${INIT_GIT:-Y}"

case "${INIT_GIT,,}" in
    y|yes)
        INIT_GIT=true
        ;;
    n|no)
        INIT_GIT=false
        ;;
    *)
        die "Please answer yes or no."
        ;;
esac

REPOSITORY_URL=""

if [[ "$INIT_GIT" == true ]]; then
    printf 'Repository URL (optional): '
    read -r REPOSITORY_URL
    REPOSITORY_URL="$(trim "$REPOSITORY_URL")"

    if [[ -n "$REPOSITORY_URL" ]]; then
        validate_url "$REPOSITORY_URL" ||
            die "Repository URL does not look like a supported Git URL."
    fi
fi

# ---------------------------------------------------------------------------
# 3. Configuration confirmation
# ---------------------------------------------------------------------------

printf '\n'
printf '%s\n' "------------------------------------------"
printf '%s\n' " Configuration"
printf '%s\n' "------------------------------------------"
printf 'Application name : %s\n' "$APPLICATION_NAME"
printf 'Project directory : %s\n' "$PROJECT_DIR"
printf 'Package/ID        : %s\n' "$PACKAGE_NAME"
printf 'Package path      : %s\n' "$PACKAGE_PATH"
printf 'Minimum SDK       : %s\n' "$MIN_SDK"
printf 'Target SDK        : %s\n' "$TARGET_SDK"
printf 'Compile SDK       : %s\n' "$COMPILE_SDK"
printf 'Language          : Kotlin\n'
printf 'UI                : Jetpack Compose\n'
printf 'Gradle DSL        : Kotlin DSL\n'
printf 'Git               : %s\n' "$([[ "$INIT_GIT" == true ]] && printf 'Enabled' || printf 'Disabled')"
printf 'Repository        : %s\n' "${REPOSITORY_URL:-Not configured}"
printf '%s\n' "------------------------------------------"
printf '\n'

printf 'Create project? [Y/n]: '
read -r CONFIRM
CONFIRM="${CONFIRM:-Y}"

case "${CONFIRM,,}" in
    y|yes)
        ;;
    n|no)
        info "Project creation cancelled."
        exit 0
        ;;
    *)
        die "Please answer yes or no."
        ;;
esac

# ---------------------------------------------------------------------------
# 4. Fetch canonical template
# ---------------------------------------------------------------------------

WORK_DIR="$(mktemp -d -t "$TEMP_PREFIX.XXXXXX")"
TEMPLATE_REPO_DIR="$WORK_DIR/repository"

printf '\n'
info "Fetching canonical template..."

git clone --quiet --depth 1 "$TEMPLATE_REPO" "$TEMPLATE_REPO_DIR" ||
    die "Unable to clone template repository."

TEMPLATE_DIR="$TEMPLATE_REPO_DIR/$TEMPLATE_DIR_NAME"

[[ -d "$TEMPLATE_DIR" ]] ||
    die "Template directory not found in repository: $TEMPLATE_DIR_NAME"

# Defensive check: the template itself must not contain generated state.
[[ ! -d "$TEMPLATE_DIR/.gradle" ]] ||
    die "Canonical template contains forbidden .gradle/ state."

[[ ! -d "$TEMPLATE_DIR/.git" ]] ||
    die "Template directory unexpectedly contains a nested .git directory."

# ---------------------------------------------------------------------------
# 5. Copy and transform template
# ---------------------------------------------------------------------------

info "Creating project directory..."
mkdir -p "$PROJECT_DIR"

info "Copying template..."
copy_template "$TEMPLATE_DIR" "$PROJECT_DIR"

# Escape context-sensitive values.
APPLICATION_NAME_KOTLIN="$(escape_kotlin_string "$APPLICATION_NAME")"
APPLICATION_NAME_XML="$(escape_xml_text "$APPLICATION_NAME")"

# Replace placeholders in text files.
# PACKAGE_PATH is handled separately because it is also a directory name.
while IFS= read -r -d '' file; do
    replace_placeholder "$file" "{{APPLICATION_NAME}}" "$APPLICATION_NAME_KOTLIN"
    replace_placeholder "$file" "{{PACKAGE_NAME}}" "$PACKAGE_NAME"
    replace_placeholder "$file" "{{APPLICATION_ID}}" "$APPLICATION_ID"
    replace_placeholder "$file" "{{PACKAGE_PATH}}" "$PACKAGE_PATH"
    replace_placeholder "$file" "{{MIN_SDK}}" "$MIN_SDK"
    replace_placeholder "$file" "{{TARGET_SDK}}" "$TARGET_SDK"
    replace_placeholder "$file" "{{COMPILE_SDK}}" "$COMPILE_SDK"
done < <(find "$PROJECT_DIR" -type f -not -path "$PROJECT_DIR/.git/*" -print0)

# The XML string resource needs XML escaping rather than Kotlin escaping.
STRINGS_FILE="$PROJECT_DIR/app/src/main/res/values/strings.xml"
if [[ -f "$STRINGS_FILE" ]]; then
    # Restore the application name specifically in the XML file with XML-safe text.
    # At this point the placeholder has already been replaced, so rewrite the
    # generated value only when necessary.
    replace_placeholder "$STRINGS_FILE" "$APPLICATION_NAME_KOTLIN" "$APPLICATION_NAME_XML"
fi

rename_package_directory "$PROJECT_DIR" "$PACKAGE_PATH"

assert_no_placeholders "$PROJECT_DIR"

# ---------------------------------------------------------------------------
# 6. Validate generated project structure
# ---------------------------------------------------------------------------

info "Validating generated project..."

required_paths=(
    "$PROJECT_DIR/settings.gradle.kts"
    "$PROJECT_DIR/build.gradle.kts"
    "$PROJECT_DIR/gradle.properties"
    "$PROJECT_DIR/app/build.gradle.kts"
    "$PROJECT_DIR/app/src/main/AndroidManifest.xml"
    "$PROJECT_DIR/app/src/main/java/$PACKAGE_PATH/MainActivity.kt"
    "$PROJECT_DIR/app/src/main/res/values/strings.xml"
    "$PROJECT_DIR/app/src/main/res/values/themes.xml"
    "$PROJECT_DIR/.gitignore"
    "$PROJECT_DIR/.editorconfig"
    "$PROJECT_DIR/README.md"
    "$PROJECT_DIR/LICENSE"
)

for required_path in "${required_paths[@]}"; do
    [[ -e "$required_path" ]] ||
        die "Generated project is missing: $required_path"
done

for forbidden_path in \
    "$PROJECT_DIR/.gradle" \
    "$PROJECT_DIR/gradle" \
    "$PROJECT_DIR/gradlew" \
    "$PROJECT_DIR/gradlew.bat" \
    "$PROJECT_DIR/local.properties"; do
    [[ ! -e "$forbidden_path" ]] ||
        die "Generated project contains forbidden path: $forbidden_path"
done

# ---------------------------------------------------------------------------
# 7. Initialize/configure Git
# ---------------------------------------------------------------------------

if [[ "$INIT_GIT" == true ]]; then
    info "Initializing Git repository..."

    (
        cd "$PROJECT_DIR"
        git init -q
        git branch -M main
        git add .
        git commit -q -m "Initial Android project"

        if [[ -n "$REPOSITORY_URL" ]]; then
            git remote add origin "$REPOSITORY_URL"
        fi
    )
fi

# ---------------------------------------------------------------------------
# 8. Final report
# ---------------------------------------------------------------------------

printf '\n'
printf '%s\n' "=========================================="
printf '%s\n' " Project created successfully"
printf '%s\n' "=========================================="
printf '\n'
printf 'Location : %s\n' "$PROJECT_DIR"
printf 'Package  : %s\n' "$PACKAGE_NAME"
printf 'SDK      : min %s / target %s / compile %s\n' \
    "$MIN_SDK" "$TARGET_SDK" "$COMPILE_SDK"
printf 'Git      : %s\n' "$([[ "$INIT_GIT" == true ]] && printf 'initialized' || printf 'not initialized')"

if [[ -n "$REPOSITORY_URL" ]]; then
    printf 'Remote   : %s\n' "$REPOSITORY_URL"
fi

printf '\n'
printf '%s\n' "Next steps:"
printf '  cd "%s"\n' "$PROJECT_DIR"
if [[ "$INIT_GIT" == true && -n "$REPOSITORY_URL" ]]; then
    printf '  git push -u origin main\n'
elif [[ "$INIT_GIT" == true ]]; then
    printf '  git remote add origin <repository-url>\n'
    printf '  git push -u origin main\n'
fi
printf '\n'
printf '%s\n' "The project is ready for the existing remote Git/build workflow."
