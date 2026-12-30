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
deb="$cache/bash-static-$BASH_VERSION_TAG.deb"
[ -f "$deb" ] || { curl -fsSL -o "$deb.part" "$BASH_URL"; mv "$deb.part" "$deb"; }
[ "$(sha256 "$deb")" = "$BASH_SHA256" ] || { echo "checksum mismatch: $deb" >&2; exit 1; }
# one file out of a .deb, which is an ar archive: macOS has no tool for all of it
unpack() { # <deb> <path in it> <to>
	python3 -I - "$@" <<-'EOF'
		import io, sys, tarfile
		deb, name, to = sys.argv[1:]
		data = open(deb, "rb").read()
		at = 8
		while at < len(data):
		    size = int(data[at + 48:at + 58])
		    if data[at:at + 16].startswith(b"data.tar"):
		        tar = tarfile.open(fileobj=io.BytesIO(data[at + 60:at + 60 + size]))
		        open(to, "wb").write(tar.extractfile(name).read())
		        break
		    at += 60 + size + size % 2
		else:
		    sys.exit("no data.tar in " + deb)
	EOF
}

pak="$dist/pak"
mkdir -p "$pak/bin"
cp "$repo/src/launch.sh" "$repo/pak.json" "$pak/"
cp -R "$repo/src/res" "$pak/"
unpack "$deb" ./usr/bin/bash-static "$pak/bin/bash"
cp "$repo/licenses/bash.LICENSE" "$pak/bin/"
echo "bash: bash-static $BASH_VERSION_TAG from Debian (GPLv3), source: https://snapshot.debian.org/package/bash/${BASH_VERSION_TAG%+b*}/" > "$pak/bin/SOURCE.txt"
chmod +x "$pak/launch.sh" "$pak/bin/bash"
(cd "$pak" && zip_all "$dist/Pocket.Native.pak.zip")

for platform in tg5040 h700; do
	mkdir -p "$dist/card/Tools/$platform"
	cp -R "$pak" "$dist/card/Tools/$platform/Pocket Native.pak"
done
(cd "$dist/card" && zip_all "$dist/Pocket-Native-NextUI.zip")
rm -rf "$pak" "$dist/card"
ls -l "$dist"
