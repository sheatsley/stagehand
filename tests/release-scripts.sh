#!/usr/bin/env bash
# Tests the guards of scripts/release.sh and scripts/update-tap.sh on throwaway
# repositories with throwaway keys: nothing real is signed, pushed or released.
# Needs git and gpg. Usage: tests/release-scripts.sh (or: make test)
set -euo pipefail
cd "$(dirname "$0")/.."

# A short path, since gpg's socket can't have a long one
WORK="$(mktemp -d /tmp/stagehand.XXXXXX)"
export GNUPGHOME="$WORK/gpg" GIT_CONFIG_GLOBAL="$WORK/gitconfig" GIT_CONFIG_NOSYSTEM=1
trap 'gpgconf --kill gpg-agent; rm -rf "$WORK"' EXIT
mkdir -m 700 "$GNUPGHOME"
mkdir "$WORK/bin"

# Two keys that gpg trusts fully: "mine" stands in for Ryan's, "other" is somebody else's
for name in mine other; do
    gpg --batch --quiet --passphrase '' --quick-gen-key "$name@example.com" ed25519 sign never 2>/dev/null
done
fingerprint() { gpg --list-keys --with-colons "$1@example.com" | awk -F: '$1 == "fpr" { print $10; exit }'; }
cat > "$GIT_CONFIG_GLOBAL" <<CONFIG
[user]
    name = Test
    email = mine@example.com
    signingkey = $(fingerprint mine)
[init]
    defaultBranch = main
[url "$WORK/tap.git"]
    insteadOf = https://github.com/sheatsley/homebrew-tap.git
CONFIG

# The scripts under test, with the stand-in key, and stubs for what they call
mkdir "$WORK/app"
cp -R scripts packaging "$WORK/app"
sed "s/^KEY=.*/KEY=\"$(fingerprint mine)\"/" scripts/update-tap.sh > "$WORK/app/scripts/update-tap.sh"
printf '#!/bin/sh\nexit 0\n' > "$WORK/bin/gh"
# While update-tap.sh waits, "merge" its pull request the way Gitea's merger does
cat > "$WORK/bin/sleep" <<STUB
#!/bin/sh
exec git -C "$WORK/tap.git" update-ref refs/heads/main refs/for/main/stagehand-9.9.9
STUB
chmod +x "$WORK/bin/gh" "$WORK/bin/sleep"
export PATH="$WORK/bin:$PATH" STAGEHAND_TAP_DIR="$WORK/tap"

# Run a command and check how it ends and what it says
#   $1  what is tested   $2  ok or fails   $3  text the output must have   rest: the command
FAILED=0
check() {
    local what="$1" want="$2" text="$3" got=ok output
    shift 3
    output="$("$@" 2>&1)" || got=fails
    if [ "$got" = "$want" ] && [[ "$output" == *"$text"* ]]; then
        echo "ok: $what"
    else
        echo "FAILED: $what ($got)"
        printf '%s\n' "$output" | sed 's/^/    /'
        FAILED=1
    fi
}

# release.sh: on a branch other than main it gets past the guards and stops there
cd "$WORK/app"
git init --quiet
git add --all
git commit --quiet --message start
git switch --quiet --create other
release() { scripts/release.sh 9.9.9; }
check "release: a plain clone passes the guards" fails "releases are cut from main" release
for key in gpg.program gpg.ssh.program core.fsmonitor core.hooksPath dotfiles.hooksPath include.path filter.x.clean; do
    git config "$key" "$WORK/none"
    check "release: refuses $key" fails "git config sets" release
    git config --unset "$key"
done
touch .git/hooks/pre-push
check "release: refuses a hook in the clone" fails "git hooks of its own" release
rm .git/hooks/pre-push

# update-tap.sh: a tap whose HEAD is signed by the right key is updated
git init --quiet --bare "$WORK/tap.git"
git -C "$WORK/tap.git" config receive.advertisePushOptions true
git clone --quiet "$WORK/tap.git" "$WORK/tap" 2>/dev/null
mkdir "$WORK/tap/scripts"
printf '#!/bin/sh\nexit 0\n' > "$WORK/tap/scripts/check.sh"
chmod +x "$WORK/tap/scripts/check.sh"
# Commit everything in the tap, signed by the key named $1, and push it
tap_commit() {
    git -C "$WORK/tap" add --all
    git -C "$WORK/tap" commit --quiet --allow-empty --message change --gpg-sign="$(fingerprint "$1")"
    git -C "$WORK/tap" push --quiet origin main
}
update() { "$WORK/app/scripts/update-tap.sh" 9.9.9 abc; }
tap_commit mine
check "tap: updated when the right key signed it" ok "Updated the tap to stagehand 9.9.9" update
check "tap: nothing to do the second time" ok "The tap already has stagehand 9.9.9" update

# A HEAD, or a new commit, signed by another key is refused although gpg trusts that key
git config --global user.signingkey "$(fingerprint other)"
echo old > "$WORK/tap/Casks/stagehand.rb"
tap_commit mine
check "tap: refuses to push a commit by another key" fails "the new tap commit is not signed by" update
tap_commit other
check "tap: refuses a HEAD by another key" fails "the tap's HEAD is not signed by" update

exit "$FAILED"
