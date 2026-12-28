# Pocket Native for NextUI

A NextUI tool pak that launches [Pocket Native](https://github.com/whovian64/pocket-native) (recompiled 3DS games) on TrimUI (`tg5040`) and Anbernic H700 (`h700`) handhelds. This repo holds the launcher only. It is not a fork of the engine.

## Commands
- `sh scripts/check.sh`: syntax, shellcheck, tests, build. Must pass before a change is done.
- `sh scripts/build.sh`: zips in `dist/`.

## Read first
- `docs/FINDINGS.md`: what is known about both codebases, with file references.
- `docs/STATUS.md`: verified, assumed, unknown, and the roadmap. Update it when something changes state.
- `docs/DEVICE_TEST.md`: what a human runs on hardware. `docs/TEST_REQUESTS.md`: the same as messages to send.

## Rules
- `src/launch.sh` is POSIX `sh` for BusyBox: no bashisms, no GNU-only flags.
- Never claim something works on a device unless a log or a person confirmed it. The tests use a stand-in engine and prove the launch chain only.
- Keep one `launch.sh` for all platforms, with differences in the `case "$PLATFORM"` block.
- Never delete, move or overwrite anything in `Pocket Native/saves`, `roms` or `games` on the card.
- Never add games, ROMs, keys, shader caches or links to them.
- Do not bundle Pocket Native's engine without a decision from the owner.
- Pin and checksum every downloaded binary in `versions.env`.
- Engine bugs go upstream; do not patch around them here without noting it in `docs/STATUS.md`.
- The pak's log gets posted in public: no network names, addresses, Bluetooth device names or raw `dmesg` in it.
- The tests keep everything in a folder of their own, so worktrees can run them at the same time.
- Same conventions as evolver79's other NextUI paks: commits as evolver79 with the noreply address, no Co-Authored-By lines, versions `vX.Y.Z` with single digits, released with `pak-release`, which uses `package.sh`.
