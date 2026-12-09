# Stagehand ledger

Status, open TODOs and decisions for this repo. Kept in sync with the
Stagehand project ledger.

## Open TODOs

- [ ] Watch automatic restore in daily use (flicker on unlock; unsaved stage
      changes get replaced). Remove it if it gets annoying.
- [ ] Check the log for `Already connected: unknown`. SidecarCore on Golden
      Gate can't report connected devices, so the false "Couldn't Connect"
      status could return.
- [ ] Before the next release: add an empty `## [Unreleased]` section to
      `CHANGELOG.md` and fix the bottom links (add `[0.2.0]`).
- [ ] Confirm whether `brew audit` accepts the build-from-source formula. If
      rejected, adjust it or keep only the cask. (Ryan decides.)
- [ ] App icon: macOS 26+ may shrink icons not made in Icon Composer onto a
      gray tile. Convert it if that happens.

## Ideas (undecided)

- `release.sh` renames the Unreleased section and updates links automatically.
- A "Show Log" menu item.

## Decisions

See "Locked decisions" in [`CLAUDE.md`](CLAUDE.md).
