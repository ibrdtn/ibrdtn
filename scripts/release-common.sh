#!/bin/bash

changelogs=(
    ibrcommon/debian/changelog
    ibrdtn/ibrdtn/debian/changelog
    ibrdtn/daemon/debian/changelog
    ibrdtn/tools/debian/changelog
)

fail() {
    echo "Error: $*" >&2
    exit 1
}

check_repository() {
    local root
    root=$(git rev-parse --show-toplevel) || fail "Not in a Git repository."
    if [ "$(pwd -P)" != "$(cd "$root" && pwd -P)" ] || [ ! -f "${changelogs[0]}" ]; then
        fail "Run this script from the repository root."
    fi
}

check_tools() {
    local tool
    for tool in git dch dpkg dpkg-parsechangelog; do
        command -v "$tool" >/dev/null || fail "Required tool not found: $tool"
    done
}

check_version() {
    if [[ ! $1 =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        fail "Version must have the form MAJOR.MINOR.PATCH: $1"
    fi
}
