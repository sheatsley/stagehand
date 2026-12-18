#!/usr/bin/env bash
# Updates the Stagehand cask in the sheatsley/tap Homebrew tap for a released
# version, removes the retired build-from-source formula if the tap still has
# it, checks the tap the way Homebrew's CI would, then commits
# (signed) and pushes the tap. Called by release.sh after the GitHub release is
# published, since the checks download the release. If a check fails, the tap is
# left unchanged: fix packaging/homebrew/ and run this script again by hand.
# Usage: scripts/update-tap.sh X.Y.Z <sha256 of Stagehand-X.Y.Z.zip>
#
# Optional environment override:
#   STAGEHAND_TAP_DIR   path to your clone of the tap (default: ~/repos/homebrew-tap)
# Its origin must be Gitea, which passes main on to GitHub. Homebrew's own clone
# pushes straight to GitHub, which would stop that copy, so it is refused.
set -euo pipefail

# Print an error and stop
die() { echo "error: $*" >&2; exit 1; }

# Work from the repository root and read the arguments
cd "$(dirname "$0")/.."
VERSION="${1:-}"
ZIP_SHA="${2:-}"
[ -n "$VERSION" ] && [ -n "$ZIP_SHA" ] || die "usage: scripts/update-tap.sh X.Y.Z <zip sha256>"

# Find the tap clone (a release must not silently skip it)
TAP_DIR="${STAGEHAND_TAP_DIR:-$HOME/repos/homebrew-tap}"
[ -d "$TAP_DIR/.git" ] || die "no clone of the tap at $TAP_DIR (set STAGEHAND_TAP_DIR)"
case "$(git -C "$TAP_DIR" remote get-url --push origin)" in
    *github.com*) die "$TAP_DIR pushes to GitHub; use a clone whose origin is Gitea" ;;
esac
[ "$(git -C "$TAP_DIR" symbolic-ref --short HEAD)" = "main" ] || die "$TAP_DIR is not on main"

# Bring the tap up to date, and refuse to build on a HEAD you didn't sign
git -C "$TAP_DIR" pull --ff-only --quiet origin main
[ "$(git -C "$TAP_DIR" log -1 --format=%G?)" = "G" ] || die "the tap's HEAD is not signed by a trusted key; inspect $TAP_DIR before releasing"
[ -z "$(git -C "$TAP_DIR" status --porcelain)" ] || die "the tap has uncommitted changes; commit or discard them first"

# Fill in the cask template
mkdir -p "$TAP_DIR/Casks"
sed -e "s/__VERSION__/$VERSION/g" -e "s/__ZIP_SHA256__/$ZIP_SHA/g" \
    packaging/homebrew/cask.rb > "$TAP_DIR/Casks/stagehand.rb"
git -C "$TAP_DIR" add Casks/stagehand.rb

# Remove the build-from-source formula (dropped after 0.2.0; Stagehand is cask only)
if [ -n "$(git -C "$TAP_DIR" ls-files -- Formula/stagehand.rb)" ]; then
    git -C "$TAP_DIR" rm --quiet -- Formula/stagehand.rb
fi

# Run the tap's checks (style, audit, livecheck); undo the edits if they fail.
# The tap was clean before this script started, so a hard reset only undoes them.
if ! "$TAP_DIR/scripts/check.sh"; then
    git -C "$TAP_DIR" reset --quiet --hard HEAD
    die "the tap's checks failed (see above); the tap was left unchanged. Fix the cause, then run: scripts/update-tap.sh $VERSION $ZIP_SHA"
fi

# Commit (signed, using Homebrew's commit message convention), confirm the signature, and push
git -C "$TAP_DIR" commit --quiet --gpg-sign -m "stagehand $VERSION"
git -C "$TAP_DIR" verify-commit HEAD >/dev/null 2>&1 || die "the new tap commit's signature did not verify; not pushing"
git -C "$TAP_DIR" push --quiet origin main

echo "Updated the tap to stagehand $VERSION"
