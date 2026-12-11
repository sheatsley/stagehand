# Stagehand ledger

Status, open TODOs and decisions for this repo. Kept in sync with the
Stagehand project ledger.

## Waiting on Ryan

### Check
- [ ] W-1 App icon on macOS 27: does it sit on a gray tile?
  macOS 26+ may shrink icons not made in Icon Composer onto a gray tile.
  If it looks fine, drop this item. If not, convert the icon with Icon Composer.

### Decide
- [ ] W-2 Pin the Brewfile SHA-256 and turn Stagehand on in the dotfiles bootstrap
  SHA-256: ca736cae765456c2f11348763927a385b6baee9a0ca59fbf07624d5ebe6d8132

## Open TODOs

None.

## Done

- Automatic restore works fine in daily use; keep it (Ryan, 2026-12-09).
- `Already connected: unknown` doesn't show in the log (Ryan, 2026-12-09).
  Reopen if it returns.
- `CHANGELOG.md` has an empty `## [Unreleased]` section and the `[0.2.0]` link.
- `brew audit` passed the build-from-source formula, but Ryan dropped it and
  kept only the cask (2026-12-10).
- Released 0.3.0 (2026-12-10). The tap has cask 0.3.0 and no
  `Formula/stagehand.rb`.
- `Brewfile` and `bootstrap-notes.txt` added (PRs 6 and 7).

## Ideas (undecided)

- `release.sh` renames the Unreleased section and updates links automatically.
- A "Show Log" menu item.

## Decisions

See "Locked decisions" in [`CLAUDE.md`](CLAUDE.md).
