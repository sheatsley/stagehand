# Stagehand ledger

Status, open TODOs and decisions for this repo. Kept in sync with the
Stagehand project ledger.

## Open TODOs

- [ ] Watch automatic restore in daily use (flicker on unlock; unsaved stage
      changes get replaced). Remove it if it gets annoying.
- [ ] Check the log for `Already connected: unknown`. SidecarCore on Golden
      Gate can't report connected devices, so the false "Couldn't Connect"
      status could return.
- [x] Before the next release: add an empty `## [Unreleased]` section to
      `CHANGELOG.md` and fix the bottom links (add `[0.2.0]`).
- [x] Confirm whether `brew audit` accepts the build-from-source formula. It
      passed, but Ryan decided to drop it and keep only the cask (2026-12-10).
      The tap loses it on the next `scripts/update-tap.sh` run.
- [ ] Release 0.3.0: after merging the changelog PR, run
      `make release VERSION=0.3.0`, then confirm `scripts/update-tap.sh`
      removed `Formula/stagehand.rb` from the tap and its `make check` passes.
- [ ] App icon: macOS 26+ may shrink icons not made in Icon Composer onto a
      gray tile. Convert it if that happens.

## Ideas (undecided)

- `release.sh` renames the Unreleased section and updates links automatically.
- A "Show Log" menu item.

## Decisions

See "Locked decisions" in [`CLAUDE.md`](CLAUDE.md).
