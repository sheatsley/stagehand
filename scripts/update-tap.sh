#!/usr/bin/env bash
# Updates the Stagehand cask in the sheatsley/tap Homebrew tap for a released
# version, removes the retired build-from-source formula if the tap still has
# it, checks the tap the way Homebrew's CI would, then commits (signed) and
# pushes that commit as a pull request, which Gitea merges by itself, commit
# unchanged, once its security review is green. Waits until GitHub, where
# Homebrew reads the tap, has the commit. Called by release.sh after the GitHub
# release is published, since the checks download the release. If a check fails,
# the tap is left unchanged: fix packaging/homebrew/ and run this script again
# by hand. Running it again also updates a pull request that is still open.
# Usage: scripts/update-tap.sh X.Y.Z <sha256 of Stagehand-X.Y.Z.zip>
#
# Optional environment override:
#   STAGEHAND_TAP_DIR   path to your clone of the tap (default: ~/repos/homebrew-tap)
# Its origin must be Gitea, which passes main on to GitHub. Homebrew's own clone
# pushes straight to GitHub, which would stop that copy, so it is refused.
set -euo pipefail

# Ryan's GPG key, which signs every commit on the tap's main
KEY="D4FA4A5C5DA6CCB90433D9921A2405C9E6BFBE34"

# Print an error and stop
die() { echo "error: $*" >&2; exit 1; }

# Succeed if the tap's HEAD has a good signature by that key, not just by any key gpg trusts
signed() { [ "$(git -C "$TAP_DIR" log -1 --format='%G? %GP')" = "G $KEY" ]; }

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
signed || die "the tap's HEAD is not signed by $KEY; inspect $TAP_DIR before releasing"
[ -z "$(git -C "$TAP_DIR" status --porcelain)" ] || die "the tap has uncommitted changes; commit or discard them first"
[ "$(git -C "$TAP_DIR" rev-parse HEAD)" = "$(git -C "$TAP_DIR" rev-parse origin/main)" ] || die "$TAP_DIR has commits that Gitea's main doesn't; get them merged or remove them first"

# However this script ends, put the clone back on Gitea's main. It is clean and
# in sync here, so this only undoes the script's own edits and commit.
trap 'git -C "$TAP_DIR" reset --quiet --hard origin/main' EXIT

# Fill in the cask template
mkdir -p "$TAP_DIR/Casks"
sed -e "s/__VERSION__/$VERSION/g" -e "s/__ZIP_SHA256__/$ZIP_SHA/g" \
    packaging/homebrew/cask.rb > "$TAP_DIR/Casks/stagehand.rb"
git -C "$TAP_DIR" add Casks/stagehand.rb

# Remove the build-from-source formula (dropped after 0.2.0; Stagehand is cask only)
if [ -n "$(git -C "$TAP_DIR" ls-files -- Formula/stagehand.rb)" ]; then
    git -C "$TAP_DIR" rm --quiet -- Formula/stagehand.rb
fi

# Nothing to do if the tap already has this release
if git -C "$TAP_DIR" diff --cached --quiet; then
    echo "The tap already has stagehand $VERSION"
    exit 0
fi

# Run the tap's checks (style, audit, livecheck)
"$TAP_DIR/scripts/check.sh" || die "the tap's checks failed (see above); the tap was left unchanged. Fix the cause, then run: scripts/update-tap.sh $VERSION $ZIP_SHA"

# Commit (signed, using Homebrew's commit message convention) and confirm the signature
git -C "$TAP_DIR" commit --quiet --gpg-sign -m "stagehand $VERSION"
signed || die "the new tap commit is not signed by $KEY; not pushing"
COMMIT="$(git -C "$TAP_DIR" rev-parse HEAD)"

# Push it as a pull request (Gitea's AGit flow), or replace the commit of the
# one still open for this version (force-push). --no-verify skips the tap's
# pre-push hook: it repeats the two checks above, and because this ref is new on
# every push it would also go through the tap's whole history, which has a
# commit GitHub signed.
git -C "$TAP_DIR" push --no-verify -o force-push origin "HEAD:refs/for/main/stagehand-$VERSION" ||
    die "could not push to the tap; it was left unchanged. Fix the cause, then run: scripts/update-tap.sh $VERSION $ZIP_SHA"

# Wait for Gitea to merge it and pass it on to GitHub: usually a few minutes
echo "Waiting for the tap's pull request to be merged and reach GitHub (safe to interrupt)..."
TRIES=0
until [ "$(git ls-remote https://github.com/sheatsley/homebrew-tap.git refs/heads/main | cut -f 1)" = "$COMMIT" ]; do
    TRIES=$((TRIES + 1))
    if [ "$TRIES" -ge 120 ]; then
        echo "error: the GitHub release is out, but the tap on GitHub doesn't have stagehand $VERSION after 20 minutes." >&2
        echo "Look at the pull request (its link is above). If it is only waiting for its review, it merges by itself." >&2
        echo "If the tap's main has moved on since, run: scripts/update-tap.sh $VERSION $ZIP_SHA" >&2
        exit 1
    fi
    sleep 10
done

echo "Updated the tap to stagehand $VERSION"
