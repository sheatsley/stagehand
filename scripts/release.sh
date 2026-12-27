#!/usr/bin/env bash
# Cuts a Stagehand release from your Mac, doing locally what a CI release job
# would do: checks the repo is clean and in sync with origin, builds the app,
# zips it, makes a signed tag, waits until Gitea (origin) has passed the tag on
# to GitHub, publishes a GitHub release with the zip attached and the matching
# CHANGELOG.md section as notes, then updates the Homebrew tap.
# Usage: scripts/release.sh X.Y.Z   (or: make release VERSION=X.Y.Z)
set -euo pipefail

REPO="sheatsley/stagehand"
NAME="Stagehand"

# Print an error and stop
die() { echo "error: $*" >&2; exit 1; }

# Work from the repository root
cd "$(dirname "$0")/.."

# Validate the version argument
VERSION="${1:-}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "usage: scripts/release.sh X.Y.Z"
TAG="v$VERSION"

# Refuse git settings and hooks of this clone's own that would run other code
# during the release. git status doesn't show them.
SETTINGS="$(git config --local --name-only --get-regexp '^(gpg|filter|include|includeif)\.|^core\.(fsmonitor|hookspath|sshcommand)$|^dotfiles\.hookspath$' || true)"
[ -z "$SETTINGS" ] || die "this clone's git config sets ${SETTINGS//$'\n'/ }; remove what you didn't add, or release from a fresh clone"
HOOKS="$(find "$(git rev-parse --git-common-dir)/hooks" -mindepth 1 ! -name '*.sample' 2>/dev/null || true)"
[ -z "$HOOKS" ] || die "this clone has git hooks of its own (${HOOKS//$'\n'/ }); remove what you didn't add, or release from a fresh clone"

# Check the GitHub CLI is installed and signed in
command -v gh >/dev/null || die "the GitHub CLI is required (brew install gh)"
gh auth status >/dev/null 2>&1 || die "sign in to GitHub first (gh auth login)"

# Check the repo is on main, clean, in sync with origin, and the tag is new
[ "$(git rev-parse --abbrev-ref HEAD)" = "main" ] || die "releases are cut from main"
[ -z "$(git status --porcelain)" ] || die "the working tree has uncommitted changes"
git fetch --quiet --tags origin main
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || die "main isn't in sync with origin/main (push or pull first)"
! git rev-parse -q --verify "refs/tags/$TAG" >/dev/null || die "tag $TAG already exists"

# Pull this version's release notes out of CHANGELOG.md
NOTES="$(awk -v v="$VERSION" '
    $0 ~ "^## \\[" v "\\]" { found = 1; next }
    found && /^## \[/      { exit }
    /^\[[^]]+\]: /         { next }
    found                  { print }
' CHANGELOG.md)"
[ -n "$(printf '%s' "$NOTES" | tr -d '[:space:]')" ] || die "add a '## [$VERSION]' section to CHANGELOG.md first"

# Build the app from scratch, since git status doesn't show leftovers in .build,
# and zip it (ditto keeps the bundle's metadata intact)
rm -rf .build build
STAGEHAND_VERSION="$VERSION" scripts/build.sh
ZIP="build/$NAME-$VERSION.zip"
ditto -c -k --keepParent "build/$NAME.app" "$ZIP"
ZIP_SHA="$(shasum -a 256 "$ZIP" | awk '{print $1}')"

# Tag the commit with a signed tag, confirm the signature, and push it (only after the build succeeded)
git tag --sign "$TAG" -m "$NAME $VERSION"
git tag --verify "$TAG" >/dev/null 2>&1 || { git tag --delete "$TAG" >/dev/null; die "the signature on tag $TAG did not verify; tag removed, nothing pushed"; }
git push --quiet origin "$TAG"

# Wait for Gitea to pass the tag on to GitHub: usually seconds, at most its next retry (15 minutes)
TAG_SHA="$(git rev-parse "refs/tags/$TAG")"
echo "Waiting for $TAG to reach GitHub..."
TRIES=0
until [ "$(git ls-remote "https://github.com/$REPO.git" "refs/tags/$TAG" | cut -f 1)" = "$TAG_SHA" ]; do
    TRIES=$((TRIES + 1))
    if [ "$TRIES" -ge 120 ]; then
        printf '%s\n' "$NOTES" > build/release-notes.md
        echo "error: $TAG is on origin but not on GitHub after 20 minutes. Once it is there, finish with:" >&2
        echo "  gh release create $TAG $ZIP --repo $REPO --title '$NAME $VERSION' --notes-file build/release-notes.md --verify-tag" >&2
        echo "  scripts/update-tap.sh $VERSION $ZIP_SHA" >&2
        exit 1
    fi
    sleep 10
done

# Publish the GitHub release with the zip attached
gh release create "$TAG" "$ZIP" \
    --repo "$REPO" \
    --title "$NAME $VERSION" \
    --notes "$NOTES" \
    --verify-tag

# Point the Homebrew cask at the new release
scripts/update-tap.sh "$VERSION" "$ZIP_SHA"

echo "Released $NAME $VERSION: https://github.com/$REPO/releases/tag/$TAG"
