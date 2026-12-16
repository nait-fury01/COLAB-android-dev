#!/usr/bin/env bash
# Compatibility entry point; new projects use the one canonical local template.
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
printf '%s\n' "create-remote-template.sh is a compatibility alias for create-android.sh."
exec "${SCRIPT_DIR}/create-android.sh" "$@"
