#!/bin/sh
# Builds dist/Pocket.Native.pak.zip (Pak Store layout: the pak's own files at the
# root) and dist/Pocket-Native-NextUI.zip (Tools/<platform>/, unzip on the card).
set -eu
repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/versions.env"
cache="$repo/.cache" dist="$repo/dist"
mkdir -p "$cache"; rm -rf "$dist"; mkdir -p "$dist"

sha256() { { sha256sum "$1" 2>/dev/null || shasum -a 256 "$1"; } | cut -c1-64; }
# the zip command isn't on every system, python3 mostly is
zip_all() { # <zip>, of the current folder
	if command -v zip >/dev/null; then zip -qr -X "$1" .; else python3 -m zipfile -c "$1" ./*; fi
}
bash_bin="$cache/bash-$BASH_VERSION_TAG"
[ -f "$bash_bin" ] || { curl -fsSL -o "$bash_bin.part" "$BASH_URL"; mv "$bash_bin.part" "$bash_bin"; }
[ "$(sha256 "$bash_bin")" = "$BASH_SHA256" ] || { echo "checksum mismatch: $bash_bin" >&2; exit 1; }

pak="$dist/pak"
mkdir -p "$pak/bin"
cp "$repo/src/launch.sh" "$repo/pak.json" "$pak/"
cp "$bash_bin" "$pak/bin/bash"
cp "$repo/licenses/bash.LICENSE" "$pak/bin/"
echo "bash: minui-bash $BASH_VERSION_TAG, https://github.com/pobega/minui-bash (GPLv3)" > "$pak/bin/SOURCE.txt"
chmod +x "$pak/launch.sh" "$pak/bin/bash"
(cd "$pak" && zip_all "$dist/Pocket.Native.pak.zip")

for platform in tg5040 h700; do
	mkdir -p "$dist/card/Tools/$platform"
	cp -R "$pak" "$dist/card/Tools/$platform/Pocket Native.pak"
done
(cd "$dist/card" && zip_all "$dist/Pocket-Native-NextUI.zip")
rm -rf "$pak" "$dist/card"
ls -l "$dist"
