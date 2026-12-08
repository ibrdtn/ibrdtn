#!/bin/bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/release-common.sh"

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 RELEASE_VERSION BASE_TAG" >&2
    exit 1
fi

version=$1
baseline=$2
check_repository
check_tools
check_version "$version"

if [ -n "$(git status --porcelain --untracked-files=normal)" ]; then
    fail "The working tree and index must be clean."
fi
if ! git rev-parse --verify --quiet "refs/tags/${baseline}^{commit}" >/dev/null; then
    fail "Baseline is not a tag pointing to a commit: $baseline"
fi
if ! git merge-base --is-ancestor "refs/tags/$baseline" HEAD; then
    fail "Baseline tag is not an ancestor of HEAD: $baseline"
fi
if git show-ref --verify --quiet "refs/tags/release/$version"; then
    fail "Release tag already exists: release/$version"
fi

for changelog in "${changelogs[@]}"; do
    current=$(dpkg-parsechangelog --file "$changelog" -S Version)
    distribution=$(dpkg-parsechangelog --file "$changelog" -S Distribution)
    if dpkg --compare-versions "$version" lt "$current" ||
       { dpkg --compare-versions "$version" eq "$current" && [ "$distribution" != UNRELEASED ]; }; then
        fail "$changelog already has version $current ($distribution)."
    fi
done

for changelog in "${changelogs[@]}"; do
    dir=${changelog%/debian/changelog}
    echo "Preparing $changelog"
    (cd "$dir" && dch -v "$version" -D UNRELEASED -- "Changes since $baseline:")
    git log --format=%s "refs/tags/$baseline..HEAD" -- "$dir" |
        while IFS= read -r subject; do
            (cd "$dir" && dch -a -- "$subject")
        done
done

echo "Review the changelogs before running scripts/finalize-release.sh."
