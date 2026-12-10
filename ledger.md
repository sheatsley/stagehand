# Stagehand ledger

Status, open TODOs and decisions for this repo. Kept in sync with the
Stagehand project ledger.

## Open TODOs

- [x] Watch automatic restore in daily use. It works fine; keep it (Ryan,
      2026-12-09).
- [x] Check the log for `Already connected: unknown`. Ryan doesn't see it
      (2026-12-09); reopen if it returns.
- [x] Before the next release: add an empty `## [Unreleased]` section to
      `CHANGELOG.md` and fix the bottom links (add `[0.2.0]`).
- [x] Confirm whether `brew audit` accepts the build-from-source formula. It
      passed, but Ryan decided to drop it and keep only the cask (2026-12-10).
      The tap loses it on the next `scripts/update-tap.sh` run.
- [x] Release 0.3.0 (2026-12-10). `scripts/update-tap.sh` committed
      "stagehand 0.3.0" to the tap after its checks passed, and
      `Formula/stagehand.rb` is gone.
- [ ] Bootstrap dependencies: after the PR adding `Brewfile` and
      `bootstrap-notes.txt` merges, Ryan pins the Brewfile's SHA-256 and turns
      the repo on in the dotfiles bootstrap.
- [ ] App icon: macOS 26+ may shrink icons not made in Icon Composer onto a
      gray tile. Convert it if that happens.

## Ideas (undecided)

- `release.sh` renames the Unreleased section and updates links automatically.
- A "Show Log" menu item.

## Decisions

See "Locked decisions" in [`CLAUDE.md`](CLAUDE.md).
