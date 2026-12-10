# Stagehand

Native macOS menu bar app that reconnects Sidecar after the screen locks and
saves and restores Stage Manager stages. Simplicity and a native look matter
more than features.

Project status, open TODOs and undecided ideas live in [`ledger.md`](ledger.md).
Update it when work starts, finishes or gets blocked.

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
- Builds, testing and releases happen on Ryan's Mac. A cloud session can edit
  code but cannot build or run it.

## Commands

- `make build`: build `build/Stagehand.app` (runs `scripts/build.sh`).
- `make run`: build, quit the running copy, and launch the new build.
- `make clean`: remove `.build/` and `build/`.
- `make release VERSION=X.Y.Z`: publish a release (runs `scripts/release.sh`).
- Logs: `tail -f ~/Library/Logs/Stagehand/stagehand.log`.
- To test Open at Login, copy `build/Stagehand.app` into `/Applications` first.
- There is no automated test suite; test by running the app.

## Release flow

1. In `CHANGELOG.md`, move `[Unreleased]` to `[X.Y.Z] - YYYY-MM-DD` and update
   the compare links at the bottom.
2. Merge that change to `main`.
3. On the Mac, with the GPG signing key available: `make release VERSION=X.Y.Z`.
   It builds, zips, makes a signed tag, publishes the GitHub release with the
   changelog section as notes, then runs `scripts/update-tap.sh`.
4. `brew update && brew upgrade --cask sheatsley/tap/stagehand`.

If the tap step fails, the GitHub release is already published. Fix
`packaging/homebrew/*.rb`, merge, then rerun the printed
`scripts/update-tap.sh X.Y.Z <sha256>`.

## Repo rules

- `CHANGELOG.md` follows Keep a Changelog; keep an `## [Unreleased]` section
  at the top.
- `scripts/build.sh` fills version, commit and copyright into the
  `Resources/Info.plist` template; don't hard-code them there.
- Credit SidecarLauncher in the README.
- The Homebrew cask is generated from `packaging/homebrew/`. Fix
  tap problems there, never in the `sheatsley/homebrew-tap` repo directly and
  never through GitHub's web interface (the tap refuses an unsigned `HEAD`).
- Releases are local. No GitHub Actions.

## Locked decisions

- One saved snapshot. No layout profiles, watchdogs or toggles. If automatic
  restore gets annoying, remove it rather than add settings.
- Native UI: standard macOS menu items modeled on Time Machine's, an About
  window mirroring About This Mac, and a template-image menu bar icon.
- Swift package plus shell scripts, Command Line Tools only, no Xcode project.
- Homebrew ships the cask only. The build-from-source formula was dropped
  after 0.2.0 because it can never go upstream.
- Stay compliant with Homebrew's rules. The long-term goal is an official
  homebrew/cask entry, blocked on notarization and notability.
- The Apple Developer account is deferred, so the app stays ad-hoc signed.
