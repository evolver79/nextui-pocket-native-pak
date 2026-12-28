#!/bin/bash
# Runs src/launch.sh against upstream's real engine/run and a stand-in engine.
# Proves the launch chain and environment only: no graphics, input or sound.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
. "$repo/versions.env"
up="$repo/.cache/upstream-$POCKET_NATIVE_COMMIT"
if [ ! -f "$up/.done" ]; then
	mkdir -p "$up"
	for f in run migrate power 3ds; do
		curl -fsSL -o "$up/$f" "https://raw.githubusercontent.com/whovian64/pocket-native/$POCKET_NATIVE_COMMIT/scripts/device/$f.sh"
	done
	touch "$up/.done"
fi
work="$(mktemp -d)"; trap 'rm -rf "$work" /tmp/pocket-native' EXIT
id=0004000000030800 failed=0
ok() { if grep -qF -- "$2" "$3"; then echo "ok   $1"; else echo "FAIL $1: no '$2' in:"; cat "$3"; failed=1; fi; }
no() { if grep -qF -- "$2" "$3"; then echo "FAIL $1"; cat "$3"; failed=1; else echo "ok   $1"; fi; }

card() { # <platform>
	sd="$work/$1" pak="$work/$1/Tools/$1/Pocket Native.pak" root="$work/$1/Pocket Native"
	rm -rf /tmp/pocket-native
	mkdir -p "$pak/bin" "$root/engine" "$root/games/$id"
	cp "$repo/src/launch.sh" "$pak/"
	cp "$up"/{run,migrate,power,3ds} "$root/engine/"
	# the app asks for a game once (status 4 and a "next" file), then quits
	cat > "$root/engine/pocket-native" <<EOS
#!/bin/sh
echo "arg=\$1 null=\$ZAKURO_FBDEV_NULL_WINDOW ld=\$LD_LIBRARY_PATH"
if [ "\$1" = --manage ] && [ ! -f "$sd/once" ]; then touch "$sd/once"; echo $id > next; exit 4; fi
EOS
	chmod +x "$root/engine/pocket-native"
	touch "$sd/libEGL.so" "$sd/libGLESv2.so"
	log="$sd/logs/Pocket Native.txt" game="$root/saves/$id/log.txt"
}
launch() { env PLATFORM="$1" DEVICE=test SDCARD_PATH="$sd" LOGS_PATH="$sd/logs" SDL_VIDEO_EGL_DRIVER="$sd/libEGL.so" SDL_VIDEO_GL_DRIVER="$sd/libGLESv2.so" "${@:2}" sh "$pak/launch.sh"; }

card tg5040; launch tg5040
ok "tg5040: the game the app picked starts" "roms/$id.3ds" "$game"
ok "tg5040: null window for PowerVR" "null=1" "$game"
ok "tg5040: back to the app and a clean end" "ended with 0" "$log"

card h700; launch h700
ok "h700: the game the app picked starts" "roms/$id.3ds" "$game"
no "h700: no null window on Mali" "null=1" "$game"
ok "h700: NextUI's EGL comes first" "ld=/tmp/pocket-native/lib:" "$game"
[ "$(readlink /tmp/pocket-native/lib/libEGL.so.1)" = "$sd/libEGL.so" ] && echo "ok   h700: libEGL.so.1 link" || { echo "FAIL h700: libEGL.so.1 link"; failed=1; }

card h700; rm -rf "$root/engine"
if launch h700; then echo "FAIL missing engine should fail"; failed=1; fi
ok "a missing engine is explained" "Missing:" "$log"

card h700; mkdir "$work/nobash"
for c in sh dirname basename mkdir chmod ln; do ln -s "$(command -v $c)" "$work/nobash/$c"; done
rm -rf "$root/engine/pocket-native"; printf '#!/bin/sh\nexit 0\n' > "$root/engine/run"
printf '#!/bin/sh\nexec %s "$@"\n' "$(command -v bash)" > "$pak/bin/bash"; chmod +x "$pak/bin/bash"
launch h700 PATH="$work/nobash" || true
[ -L /tmp/pocket-native/bin/bash ] && echo "ok   the pak's bash is used when the system has none" || { echo "FAIL pak bash"; failed=1; }
exit $failed
