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
- New Super Mario Bros. 2 (Europe) was added on the device (recompiled in 4.3 s, 1926 shaders in 7.5 min) and starts; the pictures of its opening scenes look right
- at its default cap of 30 fps, and for about 10 s at 60 (resolution 0.75), it ran at full speed

## Verified on an Anbernic RG35XXH (2026-12-30, over SSH)
- the app opens from NextUI with the official engine, picture right way up, Mali's driver from `/usr/lib`, the pad recognised
- the pak's old bash did not run there (no `libncurses.so.5`); the static one does
- New Super Mario Bros. 2 (Europe) was added on the device: 1946 shaders in 41 s
- its title screen and demo run at 59 fps, the panel's own rate, with the cap at 60: the same at 1.0 and 0.75, two runs each,
  732 MB or more free, 52 degrees. No level played there yet

## Starting resolution
The pak writes `resolution = 0.75` as Pocket Native's first settings on h700; the engine's default is 1.0. Only when there is
no `config/settings.toml`, so what a player picks in Settings stays. Seen on the RG35XXH: the pak wrote it and the engine used it.
On tg5040 it writes none since 2026-12-30, so games start at 1.0: see the runs below. That goes for the Smart Pro too, not tried there.
A card where an earlier version wrote 0.75 keeps it.

## Solved for one game: a Brick ran out of memory (2026-12-28)
New Super Mario Bros. 2 took all memory within a minute or two, at 30 and at 60 fps. Once the whole device hung until it was
powered off; later the pak's safety stop closed the game first.
- **Seen:** one thread at 100 % all along, in all 40 samples inside PowerVR's `libglslcompiler.so`, `libusc.so` and `libGLESv2.so`, started by the
  driver and not by the engine. The driver's own memory grew by some 19 MB a second, to 602 MB (674 MB at most)
- **Likely cause:** the driver recompiles shaders in the background, and frees memory on the same thread. The second half is a guess from its strings
- **Fix:** `ShaderRecompileEnable=0` in a `powervr.ini`, which the driver reads from the folder the game runs in, then `/etc`.
  With it the driver held 69 MB at most and 653 MB stayed free, through the title screen, the demo and World 1-1 at 60 fps
- The pak writes that file into each game's folder on `tg5040` (PowerVR only), also for games added meanwhile, and leaves one that is there alone.
  Seen on the Brick 2026-12-30: the pak wrote it into a folder that had none
- `ZAKURO_LOW_RAM=1` did not help by itself. Still set: in the title screen and demo at 60 fps it costs nothing, two runs each way
- `ZAKURO_MERGE_DRAWS=1`, the engine's own choice on Mali only, gained nothing there either. Not set
- the start of World 1-1 at 60 fps: 299 or 300 of 300 frames drawn every 5 s, 665 MB free; 275 to 291 shown at times, cause not known.
  The 51 fps seen once on 2026-12-28 did not come back
- The watcher stops a game under 64 MB, back to the app. It did so twice on the Brick, at 49 and 54 MB, and the device stayed up
- The same fix for the engine's own `engine/run` is in our fork, evolver79/pocket-native, branch `powervr-recompile`. Offered upstream 2026-12-30:
  https://github.com/whovian64/pocket-native/pull/220 (branch `powervr-driver`, the same content in one commit)
- Compared on the Brick 2026-12-30, the engine's own `engine/run` with and without that fix, same button presses into World 1-1, one run each:
  without it the driver went from 60 to 388 MB in some 20 s and the test stopped at 299 MB free; with it the driver stayed at 53 to 61 MB
  and 654 MB or more was free for the whole 157 s, about a minute of it after the level was opened. No level played to its end
- On a title screen without the fix the thread takes a whole core but memory stays (600 MB free or more). On 2026-12-28 it ran out in a level

## Shader building on the Brick (2026-12-30)
The engine's `--shaders`, as when a game is added, from an empty cache in a test folder; New Super Mario Bros. 2, 1927 shaders:

| Compiler threads | `powervr.ini` | Built in 40 s | All of them |
|---|---|---|---|
| 1, the engine's choice | no | 240 and 223 | not timed here; 7.5 min on 2026-12-28 |
| 1 | yes | 798 and 798 | 89 s |
| 3 (`ZAKURO_COMPILERS=3`) | yes | 1354 | not timed |
| 4 | yes | 1918 and 1919 | 45 and 48 s |

- The 435 saved shaders are byte for byte the same with 1 and 4 threads, and the game played 2.5 minutes on those from 4. 575 MB or more stayed free
- The pak does not set the threads: `ZAKURO_COMPILERS` holds while playing too, untested there. In our fork it could be for the building only
- In our fork, branch `powervr-recompile`: the engine writes `powervr.ini` itself before it draws or builds, in place of `engine/run`, and on
  PowerVR uses every core while a game is being added, not while playing. Branch `handheld` has that and the text size. Its frontend tests
  pass. `handheld` run on the Brick 2026-12-30 from a test folder, with no `powervr.ini` and no threads set: all 1927 shaders in 43.7 s, the
  same bytes as from one thread, 612 MB or more free. The game then played a minute at its title with one compiler thread and no busy driver thread,
  684 MB free. A second game, Zoo Keeper 3D (Japan), was then added through the app on the Brick: about 7 s for its 1883 shaders with 4 threads, some
  of them there already from the first game, with `powervr.ini` in its folder. The owner then
  started level 1: full speed at 30 fps, which is also the engine's default cap there, 642 MB or more free, no busy driver thread. Three shaders not in the list were compiled in the
  first 15 s, two of them 1.8 s each; the longest frame was 73 ms
- Super Mario 3D Land (Europe) was added there the same day: 1092 shaders in 98.6 s. Its title runs at full speed at the cap of 30, 674 MB free.
  About half a minute of World 1-1 with the cap at 60: full speed, no frame skipped, 649 MB free, 57 degrees, longest frame 22 ms, Mario mostly standing still.
  The game itself makes 30 pictures a second at either cap (150 top pictures of 300 frames); the fps on screen counts what the engine puts up, so it says 60
  At 1.0 in the same level, about 40 s of it with Mario moving: full speed, no frame skipped, longest frame 23 ms, the GPU 27 to 28 % busy by the driver's own count, 646 MB free
- The `gpu` percentage in the engine's log on the Brick is a thread's share of a core, not the GPU's load. That is in `/sys/kernel/debug/pvr/status`
- The pak's watcher writes `powervr.ini` for a new game about a second after its folder is there. Whether that is before its shaders start: not seen yet

## Slow frames on the Brick (2026-12-30)
World 1-1 at 0.75 and a cap of 60, one run with `ZAKURO_SLOW_FRAMES=17`; the game's speed stayed at 100 %:
- the large dips (257 to 279 shown of 300 in 5 s) are around loading and changes of scene: the engine rendered 297 to 300, the game made fewer pictures
- in the level 292 to 298 of 300 were drawn, most slow frames 17 to 24 ms, the drawing thread waiting on the GPU some 40 % of the time. There
  the game draws more passes (1480 transfers in 5 s against 900). Taken then as the GPU being the limit; the runs below say otherwise

## Resolution and interpolation on the Brick (2026-12-30)
Our fork's `handheld` build, from copies in a test folder, keys played by the engine itself (`ZAKURO_KEYS`), every run of a game from the same
saved state in World 1-1 (`ZAKURO_STATE_LOAD_AT`). About 30 s a run, the last 15 to 25 s counted, cap 60 unless noted. GPU load is the driver's
own count, averaged. Only the start of each level, Mario running back and forth and jumping; nobody watched or listened.

| Game | Setting | Runs | Drawn of 300 | Shown of 300 | GPU | Longest frame |
|---|---|---|---|---|---|---|
| New Super Mario Bros. 2 | 0.75 | 2 | 300 | 300 | 36 % | 26 ms |
| | 1.0 | 2 | 300 | 300 | 40 % | 24 ms |
| | 2.0 | 2 | 290, 292 | 290, 292 | 63 to 64 % | 30 ms |
| | 1.0, interpolation, cap 30 | 1 | 300 | 300, 150 of them the game's | 48 % | 19 ms |
| Super Mario 3D Land | 1.0 | 2 | 300 | 177, 150 of them top pictures | 33 % | 19 ms |
| | 2.0 | 2 | 300 | 177, 150 of them top pictures | 65 to 66 % | 23 ms |
| | 1.0, interpolation, cap 30 or 60 | 1 each | 300 | 300 | 58 to 59 % | 19 ms |
| | 2.0, interpolation | 1 | 278 | 183 | 64 % | 38 ms |

- 1.0 costs New Super Mario Bros. 2 no frames against 0.75 there, so the pak starts at 1.0 on tg5040
- 2.0 is clearly sharper in 3D Land, in screenshots, and keeps full speed; with interpolation as well it skips frames
- interpolation leaves double outlines on what moves: seen in 3 of 9 screenshots, on Mario, a sign and coins. The engine blends the two pictures
  where it can't match the motion (`engine/gpu/src/raster/gles/between.rs`)
- the game's speed stayed at 100 % in every counted part, at least 563 MB was free, 60 to 64 degrees. Saving a state took free memory down to 449 MB

### Two more driver settings: no gain (2026-12-30)
From the same kind of saved state, 28 s a run at 2.0, 3D Land with interpolation; two runs each of the default and the larger buffer, one without merging:

| `powervr.ini` | 3D Land drawn of 300 | GPU | New Super Mario Bros. 2 drawn of 300 | GPU |
|---|---|---|---|---|
| as the pak writes it | 278, 280 | 64 % | 297, 296 | 65 to 66 % |
| and `ParamBufferSize=16777216` | 280, 279 | 64 % | 296, 297 | 66 % |
| and `EnableMergeRender=0` | 277 | 64 % | 296 | 65 % |

- `ParamBufferSize` is 2 MB by default and grows to 36 MB at most (read from the driver's code). At 16 MB the driver held 14 MB more, so it was used
- `EnableMergeRender` is a mask, all on by default (same source). Whether the driver took the 0 was not checked otherwise
- so the pak writes neither

### The engine's drawing: nothing worth keeping (2026-12-30)
Read for tiled GPUs' usual costs and tried on the Brick, World 1-1 of New Super Mario Bros. 2 unless noted, two runs each at 2.0:
- letting go of a finished picture's depth (`glInvalidateFramebuffer` before the display transfer, once the game had cleared it unread 60 times): 3D Land's
  title 60 % GPU against 61 %, New Super Mario Bros. 2's title 78 to 79 % against 65 %, why is not known. Dropped. Not tried in a level: a new build
  refuses states saved by another, so it started at the title
- `ZAKURO_MERGE_DRAWS=1`, which only Mali has on: 64 to 65 % against 64 to 66 %, the same processor load, the same frames skipped
- the GPU load by resolution: 0.5 32 %, 1.0 40 %, 2.0 64 to 66 %. So about 30 % is there at any resolution; at a cap of 30 it is 21 % in all at 1.0
- Smooth scaling off: 36 % against 40 % at 1.0, one run each. A lighter smooth shader for the panel could save a few percent at most, and at 1.0 no frames are skipped anyway
- the engine already has half precision colours, clears inside the pass, hidden meshes left out and transfers drawn rather than computed. The GPU's clock read 702 MHz

## Larger menu text (engine patch, not in upstream or in the pak)
The engine draws its menus at 640x480 with small bitmap text and stretches that to the Brick's 1024x768. No setting changes it.
`patches/large-text.patch` (for Pocket Native 0.7.5, d16a3f8; our fork's branch `text-size`) adds a larger, sharper font and a setting for it:
Settings, Overlay, Text size, Normal or Large. Until a player picks one, `ZAKURO_LARGE_TEXT=1` makes it Large.
The pak sets that on both platforms; the official engine ignores it. The keyboard and touch screens keep the small text.
- the engine's frontend tests pass, and it builds for the handhelds. The app starts with it on both devices; nobody has reported switching the size there yet
- seen on a Brick: the Add games screen. The other screens only as pictures drawn on a PC, not in a game
- the owner's Brick and RG35XXH have our fork's `handheld` build since 2026-12-30 (2b5d3eb). Offered upstream as #221

## The original engine, 0.7.5 (2026-12-30)
Both devices ran the pak's finished zip with the engine from Pocket Native's own release, in a folder of its own on the card (`SDCARD_PATH`).
New Super Mario Bros. 2, already built, with an empty shader cache and first settings, played by the engine's `ZAKURO_KEYS` for about
2.5 minutes, the last minute of it in World 1-1, and quit with FN+START. The log, not a person, says so:
| | Brick | RG35XXH |
|---|---|---|
| shaders prepared | 1920 in 85 s | 1946 in 40 s |
| speed | 100 % | 100 % |
| frames drawn of 300, after loading | 297 to 300 | 291 to 299 |
| free memory, lowest logged | 626 MB | 646 MB |
| sound | opened, no dropouts | opened, no dropouts |
- so the pak's `powervr.ini` is enough on a Brick for this game without #220
- the app was closed by a signal in this test and picked the game by a changed `engine/run`. With our fork's build a person did both
- not tested: adding a game with the original engine

## Sound on h700
The RG35XXH had none until 2026-12-30: "Rate doesn't match (requested 32728Hz, get 32000Hz)", then "playing without sound". The system's
`/etc/asound.conf` makes the default device the hardware itself, with no rate conversion. The pak now gives the engine the same device
with ALSA's `plug` in front, through `ALSA_CONFIG_PATH`, for h700 only and without changing the system's files.
- confirmed by the owner on the RG35XXH, by ear: sound in New Super Mario Bros. 2, and the volume keys work. The device runs at 32000 Hz
- not tested: Bluetooth (NextUI's own settings for it convert the rate), and USB sound (NextUI's don't, so it may still be silent)
- the pak's log showed the warning from the first run on. Read "could not" lines also when a game ends with 0

## Pocket Native missing from the card
Until v0.1.1 the pak then closed at once and said why only in its log. Now it shows `src/res/<platform>.png` for 20 seconds with NextUI's
`show2.elf`. Seen on the RG35XXH and the Brick in screenshots; it closed by itself and NextUI's menu came back.

## Unknown until tested on a device
- [ ] Brick: a longer session, other games, sound by ear (the log has no dropouts), the volume buttons
- [ ] H700: adding and playing a game, and other models than the RG35XXH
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
- released 2026-12-30, v0.1.0 and v0.1.1, https://github.com/evolver79/nextui-pocket-native-pak. Pak Store: the form is ready, the owner sends it (only the web form adds the label their bot needs)
- decided 2026-12-30: the pak points to Pocket Native's own releases. Our fork's build was to be an optional download
- that download waits: the logo is built into the engine's menus, and its LICENSE lets a fork ship it only with whovian's written approval, else with
  a logo of its own. The engine as a whole is GPL-3.0-or-later (its multiplayer code is), so a build also needs its source and credits beside it
- ask upstream before calling it official
- the PowerVR fix is offered upstream as #220 and the text size setting as #221. With both merged, no build of our own is needed
