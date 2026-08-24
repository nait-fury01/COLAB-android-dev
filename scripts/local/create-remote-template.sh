#!/usr/bin/env bash

set -euo pipefail

TEMPLATE_DIR="android-remote-template"

echo "Creating Android remote template..."

# --------------------------------------------------------------------
# Validate destination
# --------------------------------------------------------------------

if [[ -e "$TEMPLATE_DIR" ]]; then
    echo "ERROR: '$TEMPLATE_DIR' already exists."
    echo "Remove it first if you want to recreate the template."
    exit 1
fi

# --------------------------------------------------------------------
# Create directory structure
# --------------------------------------------------------------------

mkdir -p \
    "$TEMPLATE_DIR/app/src/main/java/com/example/template" \
    "$TEMPLATE_DIR/app/src/main/res/drawable" \
    "$TEMPLATE_DIR/app/src/main/res/mipmap" \
    "$TEMPLATE_DIR/app/src/main/res/values" \
    "$TEMPLATE_DIR/app/src/test" \
    "$TEMPLATE_DIR/app/src/androidTest"

# --------------------------------------------------------------------
# .editorconfig
# --------------------------------------------------------------------

cat > "$TEMPLATE_DIR/.editorconfig" <<'EOF'
root = true

[*]
charset = utf-8
end_of_line = lf
insert_final_newline = true
indent_style = space
indent_size = 4
trim_trailing_whitespace = true

[*.{gradle.kts,kts,kt}]
ij_kotlin_code_style_defaults = KOTLIN_OFFICIAL

[*.{xml,md}]
indent_size = 2
EOF

# --------------------------------------------------------------------
# .gitignore
# --------------------------------------------------------------------

cat > "$TEMPLATE_DIR/.gitignore" <<'EOF'
# Gradle build state
.gradle/
build/
**/build/

# Local Android configuration
local.properties

# IDE files
.idea/
*.iml

# Android build outputs
*.apk
*.aab
EOF

# --------------------------------------------------------------------
# LICENSE
# --------------------------------------------------------------------

cat > "$TEMPLATE_DIR/LICENSE" <<'EOF'
TODO: Replace this placeholder with the project's license.
EOF

# --------------------------------------------------------------------
# README.md
# --------------------------------------------------------------------

cat > "$TEMPLATE_DIR/README.md" <<'EOF'
# Android Remote Build Template

This is the canonical Android project template used by the remote build
environment of the Remote-Android-Dev architecture.

The template is designed to be consumed by the remote build pipeline,
not used as the primary local development template.

## Architecture

```text
Local project
     |
     | Git
     v
Remote repository
     |
     v
Remote build environment
     |
     +-- JDK
     +-- Android SDK
     +-- Gradle
     +-- Gradle Wrapper
     |
     v
APK / AAB