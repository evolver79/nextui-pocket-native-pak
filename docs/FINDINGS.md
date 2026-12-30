# Findings

From reading source on 2026-12-28: Pocket Native 0.7.5 and NextUI at the commits in `versions.env`. Measured on hardware by us: only the sections on the Brick and the RG35XXH.

Checked again the same day for M1, against both repos (the pins are their newest commits), the Pocket Native 0.7.5 handheld zip and the NextUI 6.15.0 base zip. What changed then is marked **(corrected)** or **(new)**.

## Pocket Native
- `scripts/device/run.sh` becomes `engine/run`. `engine/run manage` opens the app, which starts games and comes back. It needs `bash`, also by name for the `migrate` script it calls.
- Exit status 4 plus a `next` file means "start this title". Status 3 means "start again".
- **(corrected)** That is the status of the `pocket-native` binary. `engine/run` itself always ends with 0, also when the app crashed or never started. A failure is only seen as an `exit status N` line in the app's or game's `log.txt`, followed by lines from `dmesg`.
- **(new)** `engine/migrate` runs at every start. When `Pocket Native` has no built games and no saves, it looks for another Pocket Native folder with games on the card (`3ds`, `n3ds`, `ports` or any folder in the root) and moves the engine there. Our pak then says "Missing" at the next start. Only for cards that already had one.
- **(new)** With the app in the card's root, it looks for games to add in the root itself, in `Pocket Native` and in `Pocket Native/roms`, not in subfolders. `.3ds`, `.cci`, `.cia`, `.cxi`, and `aes_keys.txt` beside them.
- **(new)** The engine's logs can hold personal data: names of input devices (Bluetooth ones too) when it finds no pad, MAC addresses once local wireless is on, and raw `dmesg` after a crash. Our own log leaves these out.
- Folder layout is fixed: `Pocket Native/{engine,games,roms,saves,config,...}`. The root may be anywhere.
- Display: `ZAKURO_KMS=1` tries `/dev/dri/card0`, then falls back to `/dev/fb0` (`engine/gpu/src/raster/gles/display.rs`, `new_fbdev`). It loads `libEGL.so.1` before `libEGL.so`, likewise `libGLESv2.so.2`. In the log, `the screens go through /dev/fb0` and `drawing with OpenGL ES on ...` mean the picture started.
- PowerVR: `ZAKURO_FBDEV_NULL_WINDOW` gives EGL no window. A code comment says the TrimUI Smart Pro's driver faults on Mali's window. Nothing upstream sets the variable, so the pak does. **(new)** Without it the engine tries Mali's window first and goes to none only if EGL answers `BAD_NATIVE_WINDOW`, so a driver that faults instead still needs it.
- Input (`frontend/src/input.rs`): evdev, read directly. `TRIMUI Player*` uses the Miyoo mapping; `ANBERNIC-keys` uses the H700 mapping. MENU becomes FN (316 on TrimUI, 312 on H700).
- Controls: FN tap or L3 + R2 = menu, FN + Start = quit a game, FN + Select = D-pad mode. **(corrected)** L3 stands in for FN in the combinations, not for the tap. In the app itself, B quits.
- `engine/power` changes CPU/GPU governors and the GPU's lowest speed, and restores them afterwards from `/tmp/pocket-native-governors`. **(new)** Not if `engine/run` is killed, so the pak runs `power normal` too; it does nothing when nothing was changed.
- `engine/migrate` runs at every start. An engine with no games and no saves of its own looks for another Pocket Native folder beside it or one level up, and **moves itself there in place of that one's engine**. A second engine for a test goes two folders deep, with its games put in first.
- Needs glibc 2.27 at most (read from the 0.7.5 binaries), plus `libgcc_s.so.1`. `libasound.so.2` is loaded while running, and without it there is no sound.
- TrimUI stock firmware is listed upstream as played by testers. New Super Mario Bros. 2 at 30 fps is the only game listed for the Brick, and the maintainer has no Brick. PowerVR's shader compiler can crash; since 0.7.0 the engine remembers the shader, so a game may crash once or twice before it stays up (upstream issue 156). Anbernic H700 is listed with Knulli, muOS and ROCKNIX, not the stock OS.

## NextUI
- A tool pak is `Tools/<platform>/<Name>.pak/launch.sh`. It inherits `PLATFORM`, `DEVICE`, `SDCARD_PATH`, `LOGS_PATH`, `USERDATA_PATH`, `LD_LIBRARY_PATH`.
- Paks start with the `performance` governor; NextUI resets it afterwards. **(corrected)** On `h700` it resets the GPU's lowest speed too, on `tg5040` only the CPU.
- `keymon.elf` keeps running, so volume and brightness (MENU + volume) should work in a pak. There is no power-button handling there, it is in `nextui.elf` and `minarch.elf`, and on h700 NextUI tells logind to ignore the button: assume no sleep. The PortMaster pak uses `minui-power-control` for that.
- tg5040 runs on TrimUI's stock firmware, libraries in `/usr/trimui/lib`.
- h700 runs on Anbernic's stock OS (or StockMod): Mali through fbdev, the SD card at `/mnt/sdcard`, with `/mnt/SDCARD` as a link or bind mount. NextUI exports the EGL/GLES paths it found as `SDL_VIDEO_EGL_DRIVER` and `SDL_VIDEO_GL_DRIVER`; the pak links them under the names Pocket Native looks for, in case the stock OS also has Mesa's. NextUI's own `lib` folders hold no EGL, GLES or ncurses.
- H700 cards are mounted as vfat, so no file over 4 GB. **(new)** FAT keeps times to 2 seconds, rounded down: compare a file's time only with another on the card.

## TrimUI Brick, measured 2026-12-28
Firmware 1.0.6, kernel 4.9.191, NextUI 6.15.0 (20261013-0), Pocket Native 0.7.5.
- `/bin/bash` is a link to BusyBox: it answers to `bash -c` but has no `shopt`, which `engine/migrate` needs. The pak asks for `$BASH_VERSION` and uses its own bash 5.2, which runs. Likely also why upstream's launchers fail from TrimUI's own game list (issue 164); not checked.
- glibc 2.33, `libncurses.so.5`, `libasound.so.2` and `libgcc_s.so.1` are there. EGL and GLES are PowerVR's in `/usr/lib`, GE8300, OpenGL ES 3.2.
- `/dev/dri/card0` exists but `libdrm.so.2` doesn't, so the engine goes to `/dev/fb0`, 1024x768, right way up. With the null window EGL loads `libpvrNULL_WSEGL.so`.
- The pad is `TRIMUI Player1` on `event3`. 974 MB memory, about 735 available with the app open, no swap.
- No `/sys/class/devfreq`: the engine's GPU speed settings do nothing here.
- The card is exFAT.

## Anbernic RG35XXH, measured 2026-12-30
NextUI 6.15.0 (20261013-0) on BaseOS, kernel 4.9.170, Pocket Native 0.7.5.
- BusyBox userland, no bash. `/usr/lib` is a squashfs with Mali's EGL and GLES (r20p0), Mali-G31, OpenGL ES 3.2.
- No `/dev/dri`: the engine goes to `/dev/fb0`, 640x480, right way up. The pad is `ANBERNIC-keys`, seen as an H700's.
- 973 MB memory, about 870 available before the app opens, no swap and no zram in the kernel. The card is vfat.
- CPU at most 1512 MHz. NextUI already keeps the GPU's lowest speed at its top, 648 MHz.

## Bundled bash
- Debian's `bash-static` 5.2.37 (GPLv3), from snapshot.debian.org. minui-bash, used before, needs `libncurses.so.5`: it ran on the Brick but not on the RG35XXH, which has only `libtinfo.so.6` and no bash of its own. The static one runs on both.

## Pak Store
- Needs `pak.json`, a release tag equal to its `version`, and a zip with the pak's own files at the root. The schema is in the [nextui-pak-store README](https://github.com/LoveRetro/nextui-pak-store).
