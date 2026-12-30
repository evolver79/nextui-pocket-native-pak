# Pocket Native for NextUI

Opens [Pocket Native](https://github.com/whovian64/pocket-native), which plays recompiled 3DS games, from NextUI's Tools menu. For the TrimUI Brick and Smart Pro (`tg5040`) and Anbernic RGxx H700 handhelds (`h700`).

**Alpha.** The app opens and closes cleanly on a TrimUI Brick. Playing a game, the Smart Pro and the H700 handhelds are not tested yet.

Unofficial, and not affiliated with Pocket Native or NextUI. Contains no games and no Pocket Native.

<p>
<img src="docs/screens/add-games.png" width="49%" alt="Adding games">
<img src="docs/screens/settings.png" width="49%" alt="Settings">
</p>

## Install

1. Download `pocket-native-handheld-<version>-aarch64.zip` from [Pocket Native's releases](https://github.com/whovian64/pocket-native/releases) and unzip it to the root of the SD card.
2. Unzip `Pocket.Native.pak.zip` into `Tools/tg5040/Pocket Native.pak/` (TrimUI) or `Tools/h700/Pocket Native.pak/` (Anbernic H700).
3. Put games you dumped from your own console (`.3ds`, `.cci` or `.cia`, with `aes_keys.txt` if they are encrypted) in the root of the card, not in a folder.

## Controls

| Button | In the app | In a game |
|---|---|---|
| **A** | Open / pick | |
| **B** | Quit | |
| **X** | Play / pick all | |
| **START** | Add the games picked | |
| **L1 / R1** | Switch page | |
| **MENU** (short press) | | Pocket Native's menu |
| **MENU + START** | | Back to the app (save in the game first) |

## Troubleshooting

Open an issue and attach `.userdata/<platform>/logs/Pocket Native.txt` (or `Pocket Native.prev.txt` from the previous run). It leaves out network names, addresses and Bluetooth device names. If it hangs, wait a minute before turning the handheld off, so that the log gets to the card.

## Build

`sh scripts/check.sh` runs the tests and builds, `./package.sh` only builds. More in [docs](docs).

## Licence

MIT, see [LICENSE](LICENSE). The pak bundles Debian's static [bash](https://packages.debian.org/bash-static) (GPLv3, see `licenses/`).
