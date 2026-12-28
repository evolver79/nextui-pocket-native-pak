# Findings

From reading source on 2026-12-28: Pocket Native 0.7.5 and NextUI at the commits in `versions.env`. Nothing here was measured on hardware by us.

## Pocket Native
- `scripts/device/run.sh` becomes `engine/run`. `engine/run manage` opens the app, which starts games and comes back. It needs `bash`, also by name for the `migrate` script it calls.
- Exit status 4 plus a `next` file means "start this title". Status 3 means "start again".
- Folder layout is fixed: `Pocket Native/{engine,games,roms,saves,config,...}`. The root may be anywhere.
- Display: `ZAKURO_KMS=1` tries `/dev/dri/card0`, then falls back to `/dev/fb0` (`engine/gpu/src/raster/gles/display.rs`, `new_fbdev`). It loads `libEGL.so.1` before `libEGL.so`, likewise `libGLESv2.so.2`.
- PowerVR: `ZAKURO_FBDEV_NULL_WINDOW` gives EGL no window. A code comment says the TrimUI Smart Pro's driver faults on Mali's window. Nothing upstream sets the variable, so the pak does.
- Input (`frontend/src/input.rs`): evdev, read directly. `TRIMUI Player*` uses the Miyoo mapping; `ANBERNIC-keys` uses the H700 mapping. MENU becomes FN (316 on TrimUI, 312 on H700).
- Controls: FN tap = menu, FN + Start = quit, FN + Select = D-pad mode, L3 acts as FN.
- `engine/power` changes CPU/GPU governors and restores them afterwards.
- Built on Ubuntu 18.04, so it needs an old glibc only (2.27 or lower).
- TrimUI stock firmware is listed upstream as played by testers. New Super Mario Bros. 2 at 30 fps is the only game listed for the Brick. Anbernic H700 is listed with Knulli, muOS and ROCKNIX, not the stock OS.

## NextUI
- A tool pak is `Tools/<platform>/<Name>.pak/launch.sh`. It inherits `PLATFORM`, `DEVICE`, `SDCARD_PATH`, `LOGS_PATH`, `USERDATA_PATH`, `LD_LIBRARY_PATH`.
- Paks start with the `performance` governor; NextUI resets it afterwards.
- `keymon.elf` keeps running, so volume and brightness (MENU + volume) should work in a pak. We found no power-button handling there: assume no sleep. The PortMaster pak uses `minui-power-control` for that.
- tg5040 runs on TrimUI's stock firmware, libraries in `/usr/trimui/lib`.
- h700 runs on Anbernic's stock OS (or StockMod): Mali through fbdev, the SD card at `/mnt/sdcard`, with `/mnt/SDCARD` as a link or bind mount. NextUI exports the EGL/GLES paths it found as `SDL_VIDEO_EGL_DRIVER` and `SDL_VIDEO_GL_DRIVER`; the pak links them under the names Pocket Native looks for, in case the stock OS also has Mesa's.
- H700 cards are mounted as vfat, so no file over 4 GB.

## Bundled bash
- minui-bash 1.0.0, built for tg5040, GPLv3. Needs `libncurses.so.5`, which may be missing on H700. The pak tries the system's bash first.

## Pak Store
- Needs `pak.json`, a release tag equal to its `version`, and a zip with the pak's own files at the root. The schema is in the [nextui-pak-store README](https://github.com/LoveRetro/nextui-pak-store).
