#!/bin/bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/release-common.sh"

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    echo "Usage: $0 NEXT_VERSION [DISTRIBUTION]" >&2
    exit 1
fi

next_version=$1
distribution=${2:-stable}
check_repository
check_tools
check_version "$next_version"

if [[ ! $distribution =~ ^[a-z][a-z0-9.+-]*$ ]]; then
    fail "Invalid release distribution: $distribution"
fi
if ! git diff --cached --quiet; then
    fail "The index must be clean; do not stage the changelogs."
fi
if [ -n "$(git status --porcelain --untracked-files=normal -- . \
    ':(exclude)ibrcommon/debian/changelog' \
    ':(exclude)ibrdtn/ibrdtn/debian/changelog' \
    ':(exclude)ibrdtn/daemon/debian/changelog' \
    ':(exclude)ibrdtn/tools/debian/changelog')" ]; then
    fail "Only the four changelogs may have uncommitted changes."
fi

version=$(dpkg-parsechangelog --file "${changelogs[0]}" -S Version)
check_version "$version"
for changelog in "${changelogs[@]}"; do
    current=$(dpkg-parsechangelog --file "$changelog" -S Version)
    current_distribution=$(dpkg-parsechangelog --file "$changelog" -S Distribution)
    if [ "$current" != "$version" ] || [ "$current_distribution" != UNRELEASED ]; then
        fail "$changelog must be UNRELEASED at version $version."
    fi
    if git diff --quiet -- "$changelog"; then
        fail "$changelog has no uncommitted changes to release."
    fi
done
if ! dpkg --compare-versions "$next_version" gt "$version"; then
    fail "Next development version must be greater than $version."
fi
if git show-ref --verify --quiet "refs/tags/release/$version"; then
    fail "Release tag already exists: release/$version"
fi
git var GIT_AUTHOR_IDENT >/dev/null
git var GIT_COMMITTER_IDENT >/dev/null

for changelog in "${changelogs[@]}"; do
    dir=${changelog%/debian/changelog}
    echo "Finalizing $changelog"
    (cd "$dir" && dch -r -D "$distribution" "")
done
git add -- "${changelogs[@]}"
git commit -m "Release $version" -- "${changelogs[@]}"
git tag -a "release/$version" -m "Release $version"

for changelog in "${changelogs[@]}"; do
    dir=${changelog%/debian/changelog}
    (cd "$dir" && dch -v "$next_version" -D UNRELEASED "Development revision")
done
git add -- "${changelogs[@]}"
git commit -m "Introduce development revision $next_version" -- "${changelogs[@]}"

echo "Created release/$version and the $next_version development revision. Nothing was pushed."
