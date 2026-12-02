#!/usr/bin/env bash
#
# Renames the project package and optionally changes the version.
#
# Usage:
#   ./src/rename.sh <new-name> [new-version]
#
# Examples:
#   ./src/rename.sh trash
#   ./src/rename.sh trash 1.2.0
#
# The package de.consolecrafter.example becomes de.consolecrafter.<new-name>.
# The jar is built as build/libs/de.consolecrafter.<new-name>-<version>.jar.

set -euo pipefail

BASE_PACKAGE="de.consolecrafter"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname -- "$SCRIPT_DIR")"
BUILD_FILE="$ROOT_DIR/build.gradle"
SETTINGS_FILE="$ROOT_DIR/settings.gradle"
JAVA_ROOT="$ROOT_DIR/src/main/java"

usage() {
    echo "Usage: $0 <new-name> [new-version]" >&2
    echo "Example: $0 trash 1.2.0" >&2
    exit 1
}

[[ $# -ge 1 && $# -le 2 ]] || usage

new_name="$1"
new_version="${2:-}"

if [[ ! "$new_name" =~ ^[a-z][a-z0-9_]*$ ]]; then
    echo "Error: new name must match ^[a-z][a-z0-9_]*$ (for example: trash)." >&2
    exit 1
fi

case "$new_name" in
    abstract|assert|boolean|break|byte|case|catch|char|class|const|continue|default|do|double|else|enum|extends|final|finally|float|for|goto|if|implements|import|instanceof|int|interface|long|native|new|package|private|protected|public|return|short|static|strictfp|super|switch|synchronized|this|throw|throws|transient|try|void|volatile|while|true|false|null|var|record|sealed|permits|yield)
        echo "Error: '$new_name' is a Java keyword and cannot be used as a package name." >&2
        exit 1
        ;;
esac

if [[ -n "$new_version" && ! "$new_version" =~ ^[0-9][A-Za-z0-9._-]*$ ]]; then
    echo "Error: version must match ^[0-9][A-Za-z0-9._-]*$ (for example: 1.2.0)." >&2
    exit 1
fi

[[ -f "$BUILD_FILE" ]] || { echo "Error: build.gradle not found: $BUILD_FILE" >&2; exit 1; }
[[ -f "$SETTINGS_FILE" ]] || { echo "Error: settings.gradle not found: $SETTINGS_FILE" >&2; exit 1; }
[[ -d "$JAVA_ROOT" ]] || { echo "Error: Java source directory not found: $JAVA_ROOT" >&2; exit 1; }

old_name="$(sed -n "s/.*${BASE_PACKAGE//./\\.}\.\([a-z][a-z0-9_]*\).*/\1/p" "$SETTINGS_FILE" | head -n1)"
[[ -n "$old_name" ]] || { echo "Error: could not read project name from $SETTINGS_FILE" >&2; exit 1; }

if sed --version >/dev/null 2>&1; then
    sed_inplace=(sed -i)
else
    sed_inplace=(sed -i '')
fi

if [[ "$new_name" != "$old_name" ]]; then
    base_path="${BASE_PACKAGE//./\/}"
    old_dir="$JAVA_ROOT/$base_path/$old_name"
    new_dir="$JAVA_ROOT/$base_path/$new_name"

    [[ -d "$old_dir" ]] || { echo "Error: package directory not found: $old_dir" >&2; exit 1; }
    [[ ! -e "$new_dir" ]] || { echo "Error: target package directory already exists: $new_dir" >&2; exit 1; }

    mv "$old_dir" "$new_dir"

    while IFS= read -r -d '' file; do
        "${sed_inplace[@]}" "s/${BASE_PACKAGE//./\\.}\.$old_name/$BASE_PACKAGE.$new_name/g" "$file"
    done < <(find "$JAVA_ROOT" -type f -name '*.java' -print0)

    "${sed_inplace[@]}" "s/${BASE_PACKAGE//./\\.}\.$old_name/$BASE_PACKAGE.$new_name/g" "$BUILD_FILE" "$SETTINGS_FILE"
fi

if [[ -n "$new_version" ]]; then
    "${sed_inplace[@]}" "s/^version[[:space:]]*=.*$/version = '$new_version'/" "$BUILD_FILE"
fi

final_version="$(sed -n "s/^version[[:space:]]*=[[:space:]]*'\([^']*\)'.*/\1/p" "$BUILD_FILE" | head -n1)"
echo "Project: ${BASE_PACKAGE}.${new_name} (version ${final_version})"
echo "Jar:     build/libs/${BASE_PACKAGE}.${new_name}-${final_version}.jar"
echo "Build:   ./gradlew clean build"
echo "Run:     java -jar build/libs/${BASE_PACKAGE}.${new_name}-${final_version}.jar"
