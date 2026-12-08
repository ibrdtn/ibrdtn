#!/bin/bash

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/release-common.sh"

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 RELEASE_VERSION BASE_TAG_OR_COMMIT" >&2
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
if baseline_commit=$(git rev-parse --verify --quiet "refs/tags/${baseline}^{commit}"); then
    :
elif [[ $baseline =~ ^[0-9a-fA-F]{4,64}$ ]]; then
    baseline_commit=$(git rev-parse --disambiguate="$baseline")
    if [[ ! $baseline_commit =~ ^[0-9a-f]+$ ]] ||
       [ "$(git cat-file -t "$baseline_commit")" != commit ]; then
        fail "Baseline SHA must identify a unique commit: $baseline"
    fi
else
    fail "Baseline must be a tag or commit SHA: $baseline"
fi
if ! git merge-base --is-ancestor "$baseline_commit" HEAD; then
    fail "Baseline is not an ancestor of HEAD: $baseline"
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
    git log --format=%s "$baseline_commit..HEAD" -- "$dir" |
        while IFS= read -r subject; do
            (cd "$dir" && dch -a -- "$subject")
        done
done

echo "Review the changelogs before running scripts/finalize-release.sh."
