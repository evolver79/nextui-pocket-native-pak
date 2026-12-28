# Status

## Verified (stand-in engine on x86 Linux)
- pak -> `engine/run` -> app -> game -> app -> clean exit, for both platforms
- the right variables per platform, a missing engine explained, fallback to the pak's bash
- the log tells how the app and each game ended, though `engine/run` always ends with 0
- after a killed `engine/run`: what it left running is stopped, CPU and GPU speeds are put back
- a card that can't be written is told apart from other failures (that log is only in `/tmp/pocket-native/log.txt`)
- the same tests under BusyBox (Alpine) and bash 3.2, and a run from a real FAT filesystem. Not yet run on macOS itself

## Verified on a TrimUI Brick (2026-12-28, over SSH, details in FINDINGS)
- the app opens from NextUI, picture right way up, R1 and B work (events sent to the pad's device, not pressed by hand)
- B goes back to a working NextUI, and so does killing the app or `engine/run`; the log tells which

## Unknown until tested on a device
- [ ] Brick: adding and playing a game, sound, buttons by hand
- [ ] H700 (RG35XX SP): the same, plus which bash and EGL are used
- [ ] shader preparation finishes without running out of memory
- [ ] volume and brightness in a game, and whether letting go of MENU after changing brightness also opens the game menu
- [ ] the picture's direction on panels mounted sideways (RG28XX)
- [ ] power button and lid in a game
- [ ] games over 4 GB, and building games on the device

## Roadmap
1. **M1, works:** first successful run on a Brick, then on an RG35XX SP. Fix what the logs show.
2. **M2, friendly:** on-screen messages for errors (today they only reach the log), sleep/power handling, screen restore after a crash.
3. **M3, integrated:** optional 3DS emulator pak so each game shows in NextUI's list (`Roms/Nintendo 3DS (N3DS)/`), box art, game time tracking. Check that the tag is free first.
4. **M4, released:** README with screenshots, CI release on tag, Pak Store submission, a note upstream so NextUI gets on their list.

## Decisions for the owner
- repo name and author in `pak.json`, licence for this repo's own code
- ask upstream before calling it official, or before bundling or downloading their engine
