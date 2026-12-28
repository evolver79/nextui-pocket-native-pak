# Device test

Back up `Pocket Native/saves` first if there are any.

1. Unzip `pocket-native-handheld-<version>-aarch64.zip` from Pocket Native's releases to the root of the NextUI card.
2. Unzip `dist/Pocket-Native-NextUI.zip` to the same place. On macOS use `unzip -o <zip> -d /Volumes/<card>`: Finder's Replace deletes the `Tools` folder that is there.
3. Tools > Pocket Native. Add your own dumped game, preferably New Super Mario Bros. 2.

| Check | Result |
|---|---|
| Device, NextUI version, Pocket Native version | |
| The app opens, picture right way up | |
| Buttons, MENU opens the in-game menu | |
| A game builds, shaders finish, it plays (fps) | |
| Sound, volume keys | |
| Power button / lid in a game | |
| MENU + Start: back to the app, then NextUI | |

Collect:
- `.userdata/<platform>/logs/Pocket Native.txt`
- `Pocket Native/config/manage/log.txt`
- `Pocket Native/saves/<title id>/log.txt`
