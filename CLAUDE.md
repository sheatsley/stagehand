# Stagehand

Native macOS menu bar app that reconnects Sidecar after the screen locks and
saves and restores Stage Manager stages. Simplicity and a native look matter
more than features.

Open work and undecided ideas live only in the issues on Gitea
(`sheatsley/stagehand`), where branches and pull requests live too. Items
waiting on Ryan carry the `waiting-on-ryan` label (plus `decide` for a
question); his Reminders are built from those. GitHub has a copy of `main` and
the tags, and the releases people download.

## Toolchain

- Swift package (`Package.swift`, sources in `Sources/Stagehand/`) plus shell
  scripts in `scripts/`. No Xcode project; Xcode Command Line Tools only.
- Apple silicon, macOS 14+. Bundle ID `me.sheatsley.stagehand`.
- Editor: VS Code with the Swift extension.
- The `ld: search path … CommandLineTools …` warning during builds is harmless.
- `Brewfile` and `bootstrap-notes.txt` declare setup for Ryan's dotfiles
  bootstrap: plain `brew "…"` lines only (no taps, options or Ruby), for
  releases (`gh`, `gnupg`). Ryan pins the Brewfile's SHA-256, so call out any
  change to it in the PR description.
- Code from Claude's VM hasn't run on a real Mac. Say so in the pull request and
  list what Ryan should check; see "Ryan only".

## Commands

All of these except `make test` and `make clean` need a Mac.

- `make build`: build `build/Stagehand.app` (runs `scripts/build.sh`).
- `make run`: build, quit the running copy, and launch the new build.
- `make test`: test the release scripts' guards (`tests/release-scripts.sh`),
  also on Linux. Run it after changing `scripts/release.sh` or `update-tap.sh`.
- `make clean`: remove `.build/` and `build/`.
- `make release VERSION=X.Y.Z`: publish a release (runs `scripts/release.sh`).
- Logs: `tail -f ~/Library/Logs/Stagehand/stagehand.log`.
- To test Open at Login, copy `build/Stagehand.app` into `/Applications` first.
- The app has no automated tests; test it by running it.

## Ryan only

These can't be done in Claude's VM. Give Ryan the exact command and what to look
for, and work from what he reports.

- **Build and run:** `make build` and `make run` need macOS with Swift, `sips`,
  `iconutil`, `plutil` and `codesign`. Trying a pull request before merging runs
  its code as Ryan, so he reads all of its diff first, then runs it in a
  throwaway clone, never in `~/repos/stagehand`, where releases are made:

  ```sh
  cd ~/repos/stagehand && git fetch origin
  git diff origin/main...origin/claude/<topic>
  # Only if all of that is fine:
  TRY="$(mktemp -d)" && git clone -q . "$TRY" &&
    git -C "$TRY" fetch -q origin refs/remotes/origin/claude/<topic> &&
    git -C "$TRY" switch -q --detach FETCH_HEAD && make -C "$TRY" run
  ```
- **Test the app:** Sidecar needs the iPad, and Stage Manager, lock and unlock,
  Open at Login, the menu, the About window and the icons need a real desktop.
  Ryan sends the end of the log and any screenshots, including new ones for
  `docs/images/`.
- **Release:** `make release` needs the Mac, the GPG key on the YubiKey, and the
  GitHub token for `gh`. Tags and GitHub releases are Ryan's alone.
- **Update the tap:** `scripts/update-tap.sh` needs Homebrew, whose checks it
  runs, and the GPG key.
- **Check the cask:** `brew style`, `brew audit`, `brew livecheck`, and
  installing or upgrading it.
- **Approve `Brewfile`:** Ryan pins its SHA-256 in the dotfiles.
- **GitHub and Apple accounts:** repository settings, issues from other people,
  the Apple Developer account, notarization and a homebrew/cask submission.

## Release flow

1. In `CHANGELOG.md`, move `[Unreleased]` to `[X.Y.Z] - YYYY-MM-DD` and update
   the compare links at the bottom.
   Claude does this in a pull request.
2. Ryan merges it with `prmerge stagehand <N>`.
3. Ryan, on an up-to-date `main` in `~/repos/stagehand` on the Mac:
   `gtok github make release VERSION=X.Y.Z` (`gh` needs the GitHub token).
   It builds, zips, pushes a signed tag to Gitea, waits until Gitea has passed
   it on to GitHub, publishes the GitHub release with the changelog section as
   notes, then runs `scripts/update-tap.sh`. That makes a signed commit in
   `~/repos/homebrew-tap` (`STAGEHAND_TAP_DIR` overrides it), pushes it as a
   pull request (`refs/for/main/stagehand-X.Y.Z`), and waits until GitHub has
   it. The homelab's merger lands it, commit unchanged, once its
   `security-review` is green, if the tap is in the homelab's `GATED_REPOS`.
4. Ryan upgrades, only if the HEAD of Homebrew's own clone of the tap, which comes
   from GitHub, is signed by his key:

   ```sh
   brew update
   if [ "$(git -C "$(brew --repository sheatsley/tap)" log -1 --format='%G? %GP')" = \
        "G D4FA4A5C5DA6CCB90433D9921A2405C9E6BFBE34" ]; then
     HOMEBREW_NO_AUTO_UPDATE=1 brew upgrade --cask sheatsley/tap/stagehand
   else
     echo "Not upgraded: Ryan's key didn't sign the tap's HEAD"
   fi
   ```

`release.sh` refuses a clone whose own git config or hooks would run other code,
and builds from scratch.

If the tag isn't on GitHub after 20 minutes, the script stops and prints the two
commands that finish the release. `update-tap.sh` refuses a tap clone that pushes
to GitHub, such as Homebrew's own: a commit that only GitHub has stops the copy
from Gitea.

If the tap step fails, the GitHub release is already published. Fix
`packaging/homebrew/*.rb`, merge, then rerun the printed
`scripts/update-tap.sh X.Y.Z <sha256>`. Rerunning it is safe: it updates the pull
request if that is still open, and does nothing if the tap has the release.

## Repo rules

- `CHANGELOG.md` follows Keep a Changelog; keep an `## [Unreleased]` section
  at the top.
- `scripts/build.sh` fills version, commit and copyright into the
  `Resources/Info.plist` template; don't hard-code them there.
- Credit SidecarLauncher in the README.
- The Homebrew cask is generated from `packaging/homebrew/`. Fix
  tap problems there, never in the `sheatsley/homebrew-tap` repo directly and
  never through GitHub's web interface (`update-tap.sh` and the dotfiles refuse
  a tap whose `HEAD` Ryan didn't sign).
- Releases are local. No GitHub Actions.

## Locked decisions

- Automatic restore stays; it works fine in daily use (Ryan, 2026-12-09).
- One saved snapshot. No layout profiles, watchdogs or toggles. If automatic
  restore gets annoying, remove it rather than add settings.
- No "Show Log" menu item; the README says where the log is (Ryan, 2026-12-16).
- The changelog's `[Unreleased]` section is renamed in the release's pull
  request, not by `release.sh` (Ryan, 2026-12-16).
- Native UI: standard macOS menu items modeled on Time Machine's, an About
  window mirroring About This Mac, and a template-image menu bar icon.
- Swift package plus shell scripts, Command Line Tools only, no Xcode project.
- Homebrew ships the cask only. The build-from-source formula was dropped
  after 0.2.0 because it can never go upstream.
- Stay compliant with Homebrew's rules. The long-term goal is an official
  homebrew/cask entry, blocked on notarization and notability.
- The Apple Developer account is deferred, so the app stays ad-hoc signed.
