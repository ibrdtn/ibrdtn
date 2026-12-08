#!/bin/bash

set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export HOME="$test_dir"
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export DEBFULLNAME="Release Test" DEBEMAIL="release-test@example.invalid"
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

mkdir "$test_dir/repo"
cd "$test_dir/repo"
git init -q
git config user.name "Release Test"
git config user.email "release-test@example.invalid"
git config commit.gpgsign false
git config tag.gpgsign false
mkdir -p scripts ibrcommon/debian ibrdtn/{ibrdtn,daemon,tools}/debian
cp "$root"/scripts/{do-release,finalize-release,release-common}.sh scripts/

changelogs=(
    ibrcommon/debian/changelog
    ibrdtn/ibrdtn/debian/changelog
    ibrdtn/daemon/debian/changelog
    ibrdtn/tools/debian/changelog
)
packages=(ibrcommon ibrdtn ibrdtnd ibrdtn-tools)
for i in "${!changelogs[@]}"; do
    printf '%s (1.0.1) stable; urgency=medium\n\n  * Previous release\n\n -- Release Test <release-test@example.invalid>  Tue, 24 Feb 2015 07:48:12 +0100\n' \
        "${packages[$i]}" > "${changelogs[$i]}"
done
git add .
git commit -qm "Initial release" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"
baseline_sha=$(git rev-parse HEAD)
git tag -a release/1.0.1 -m "Release 1.0.1"
echo change > ibrcommon/change
git add ibrcommon/change
git commit -qm "--fix backslash \\ and leading dash" -m "Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>"

expect_failure() {
    local message=$1
    shift
    if "$@" >"$test_dir/output" 2>&1; then
        echo "Expected failure: $*" >&2
        exit 1
    fi
    grep -F -- "$message" "$test_dir/output" >/dev/null
}

expect_failure "Baseline must be a tag or commit SHA" scripts/do-release.sh 1.1.0 release/missing
expect_failure "Baseline SHA must identify a unique commit" scripts/do-release.sh 1.1.0 ffffffffffffffffffffffffffffffffffffffff
blob_sha=$(git rev-parse HEAD:ibrcommon/change)
expect_failure "Baseline SHA must identify a unique commit" scripts/do-release.sh 1.1.0 "$blob_sha"
git diff --exit-code --quiet
orphan=$(printf 'Unrelated history\n\nCo-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>\n' |
    git commit-tree 'HEAD^{tree}')
git tag -a release/unrelated "$orphan" -m "Unrelated history"
expect_failure "not an ancestor" scripts/do-release.sh 1.1.0 release/unrelated
expect_failure "not an ancestor" scripts/do-release.sh 1.1.0 "$orphan"
expect_failure "Release tag already exists" scripts/do-release.sh 1.0.1 release/1.0.1
expect_failure "already has version" scripts/do-release.sh 1.0.0 release/1.0.1
echo unrelated > unrelated
expect_failure "must be clean" scripts/do-release.sh 1.1.0 release/1.0.1
rm unrelated

mkdir "$test_dir/failing-bin"
cat > "$test_dir/failing-bin/dch" <<'EOF'
#!/bin/bash
if [ "$1" = -a ]; then
    echo "Simulated changelog failure" >&2
    exit 1
fi
exec "$REAL_DCH" "$@"
EOF
chmod +x "$test_dir/failing-bin/dch"
export REAL_DCH
REAL_DCH=$(command -v dch)
expect_failure "Simulated changelog failure" env PATH="$test_dir/failing-bin:$PATH" \
    scripts/do-release.sh 1.1.0 release/1.0.1
test "$(dpkg-parsechangelog --file ibrdtn/ibrdtn/debian/changelog -S Version)" = 1.0.1
test -z "$(git tag -l release/1.1.0)"
git restore --worktree ibrcommon/debian/changelog

git tag -d release/1.0.1 >/dev/null
scripts/do-release.sh 1.1.0 "$baseline_sha"
grep -F -- "Changes since $baseline_sha:" ibrcommon/debian/changelog >/dev/null
grep -F -- '--fix backslash \ and leading dash' ibrcommon/debian/changelog >/dev/null
git restore --worktree -- "${changelogs[@]}"
short_sha=${baseline_sha:0:8}
scripts/do-release.sh 1.1.0 "$short_sha"
grep -F -- "Changes since $short_sha:" ibrcommon/debian/changelog >/dev/null
grep -F -- '--fix backslash \ and leading dash' ibrcommon/debian/changelog >/dev/null
git restore --worktree -- "${changelogs[@]}"
git tag -a release/1.0.1 "$baseline_sha" -m "Release 1.0.1"

scripts/do-release.sh 1.1.0 release/1.0.1
grep -F -- '--fix backslash \ and leading dash' ibrcommon/debian/changelog >/dev/null
expect_failure "must be greater" scripts/finalize-release.sh 1.0.1
git tag -a release/1.1.0 -m "Already exists"
expect_failure "Release tag already exists" scripts/finalize-release.sh 1.2.0
git tag -d release/1.1.0 >/dev/null
git add ibrcommon/debian/changelog
expect_failure "index must be clean" scripts/finalize-release.sh 1.2.0
git restore --staged ibrcommon/debian/changelog
echo unrelated > unrelated
expect_failure "Only the four changelogs" scripts/finalize-release.sh 1.2.0
rm unrelated

scripts/finalize-release.sh 1.2.0
test "$(git log -1 --format=%s release/1.1.0)" = "Release 1.1.0"
test "$(git log -1 --format=%s)" = "Introduce development revision 1.2.0"
test -z "$(git status --porcelain)"
for changelog in "${changelogs[@]}"; do
    test "$(dpkg-parsechangelog --file "$changelog" -S Version)" = 1.2.0
    test "$(dpkg-parsechangelog --file "$changelog" -S Distribution)" = UNRELEASED
    git show "release/1.1.0:$changelog" > "$test_dir/changelog"
    test "$(dpkg-parsechangelog --file "$test_dir/changelog" -S Version)" = 1.1.0
    test "$(dpkg-parsechangelog --file "$test_dir/changelog" -S Distribution)" = stable
done

scripts/do-release.sh 1.2.0 release/1.1.0
for changelog in "${changelogs[@]}"; do
    test "$(dpkg-parsechangelog --file "$changelog" -S Version)" = 1.2.0
    test "$(dpkg-parsechangelog --file "$changelog" -S Distribution)" = UNRELEASED
done
echo "Release workflow tests passed."
