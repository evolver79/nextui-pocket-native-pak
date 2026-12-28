# Status

## Verified (stand-in engine on x86 Linux)
- pak -> `engine/run` -> app -> game -> app -> clean exit, for both platforms
- the right variables per platform, a missing engine explained, fallback to the pak's bash

## Unknown until tested on a device
- [ ] Brick: picture, buttons, sound, clean return to NextUI
- [ ] H700 (RG35XX SP): the same, plus which bash and EGL are used
- [ ] shader preparation finishes without running out of memory
- [ ] volume and brightness in a game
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
