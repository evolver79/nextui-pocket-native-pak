# Device test

Back up `Pocket Native/saves` first if there are any.

1. Unzip `pocket-native-handheld-<version>-aarch64.zip` from Pocket Native's releases to the root of the NextUI card.
2. Unzip `dist/Pocket-Native-NextUI.zip` to the same place. On macOS use `unzip -o <zip> -d /Volumes/<card>`: Finder's Replace deletes the `Tools` folder that is there.
3. Put a game you dumped yourself (`.3ds`, `.cci` or `.cia`, and `aes_keys.txt` if it is encrypted) in the root of the card, not in a folder. Preferably New Super Mario Bros. 2.
4. Tools > Pocket Native > Add games: A picks, Start builds. Then L1 to Games, X to play.
5. If it hangs: wait a minute, so the log gets to the card, then hold the power button.

| Check | Result |
|---|---|
| Device, NextUI version, Pocket Native version | |
| The app opens, picture right way up | |
| Buttons, MENU opens the in-game menu | |
| A game builds, shaders finish, it plays (fps) | |
| Sound, volume keys, MENU + volume for brightness | |
| Power button / lid in a game | |
| MENU + Start: back to the app. B: back to NextUI | |

Collect:
- `.userdata/<platform>/logs/Pocket Native.txt` and `Pocket Native.prev.txt`, the run before. `.userdata` is hidden: Cmd+Shift+. shows it in Finder.

Only if those don't explain it, and in private as they can name networks and devices: `log.txt` and `log.prev.txt` in `Pocket Native/config/manage` and `Pocket Native/saves/<title id>`.
