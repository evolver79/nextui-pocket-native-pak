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
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
# launch.sh keeps its links there, so that worktrees can run this side by side
export TMPDIR="$work/tmp"; mkdir "$TMPDIR"
links="$TMPDIR/pocket-native"
id=0004000000030800 failed=0
ok() { if grep -qF -- "$2" "$3"; then echo "ok   $1"; else echo "FAIL $1: no '$2' in:"; cat "$3"; failed=1; fi; }
no() { if grep -qF -- "$2" "$3"; then echo "FAIL $1"; cat "$3"; failed=1; else echo "ok   $1"; fi; }

card() { # <platform>
	sd="$work/$1" pak="$work/$1/Tools/$1/Pocket Native.pak" root="$work/$1/Pocket Native"
	rm -rf "$sd" "$links"
	mkdir -p "$pak/bin" "$root/engine" "$root/games/$id"
	cp "$repo/src/launch.sh" "$repo/pak.json" "$pak/"
	cp "$up"/{run,migrate,power,3ds} "$root/engine/"
	# the app asks for a game once (status 4 and a "next" file), then quits
	cat > "$root/engine/pocket-native" <<EOS
#!/bin/sh
echo "arg=\$1 null=\$ZAKURO_FBDEV_NULL_WINDOW low=\$ZAKURO_LOW_RAM large=\$ZAKURO_LARGE_TEXT alsa=\$ALSA_CONFIG_PATH ld=\$LD_LIBRARY_PATH"
if [ "\$1" = --manage ] && [ ! -f "$sd/once" ]; then touch "$sd/once"; echo $id > next; exit 4; fi
EOS
	chmod +x "$root/engine/pocket-native"
	touch "$sd/libEGL.so" "$sd/libGLESv2.so"
	log="$sd/logs/Pocket Native.txt" game="$root/saves/$id/log.txt"
}
launch() { env PLATFORM="$1" DEVICE=test SDCARD_PATH="$sd" LOGS_PATH="$sd/logs" SDL_VIDEO_EGL_DRIVER="$sd/libEGL.so" SDL_VIDEO_GL_DRIVER="$sd/libGLESv2.so" LD_LIBRARY_PATH=/nextui/lib "${@:2}" sh "$pak/launch.sh"; }

card tg5040; mkdir -p "$root/games/mine"; echo "my own" > "$root/games/mine/powervr.ini"
launch tg5040
ok "tg5040: the driver's shader recompiling is off" "ShaderRecompileEnable=0" "$root/games/$id/powervr.ini"
ok "tg5040: driver settings already there are kept" "my own" "$root/games/mine/powervr.ini"
no "and not added to" "ShaderRecompileEnable" "$root/games/mine/powervr.ini"
ok "tg5040: the game the app picked starts" "roms/$id.3ds" "$game"
ok "tg5040: null window for PowerVR" "null=1" "$game"
ok "tg5040: larger text" "large=1" "$game"
ok "tg5040: fewer shaders kept" "low=1" "$game"
[ ! -e "$root/config/settings.toml" ] && echo "ok   tg5040: a first start keeps the engine's own resolution, 1.0" || { echo "FAIL tg5040: settings written"; failed=1; }
ok "tg5040: back to the app and a clean end" "ended with 0" "$log"

card h700; launch h700
ok "h700: the game the app picked starts" "roms/$id.3ds" "$game"
[ ! -e "$root/games/$id/powervr.ini" ] && echo "ok   h700: no PowerVR settings" || { echo "FAIL h700: PowerVR settings"; failed=1; }
ok "h700: larger text" "large=1" "$game"
no "h700: no null window on Mali" "null=1" "$game"
ok "h700: NextUI's EGL comes first" "ld=$links/lib:/nextui/lib" "$game"
[ "$(readlink "$links/lib/libEGL.so.1")" = "$sd/libEGL.so" ] && echo "ok   h700: libEGL.so.1 link" || { echo "FAIL h700: libEGL.so.1 link"; failed=1; }

ok "h700: a first start draws at 0.75" "resolution = 0.75" "$root/config/settings.toml"
printf 'pcm.!default {\n\ttype hw\n}\n' > "$work/asound.conf"; touch "$work/alsa-base.conf"
sound() { launch "$1" ASOUND_CONF="$work/asound.conf" ALSA_BASE="$work/alsa-base.conf"; }
card h700; sound h700
ok "h700: the sound's rate is converted" "alsa=$links/alsa.conf" "$game"
ok "h700: on top of the system's own sound settings" "<$work/alsa-base.conf>" "$links/alsa.conf"
ok "h700: with the system's device kept" "pcm.pocket_native {" "$links/asound.conf"
ok "h700: and used" 'slave.pcm "pocket_native"' "$links/asound.conf"
card tg5040; sound tg5040
no "tg5040: sound is left as it is" "alsa=$links" "$game"
card h700; launch h700 ASOUND_CONF="$work/none"
no "h700: without sound settings it is left alone" "alsa=$links" "$game"
echo "resolution = 2.0" > "$root/config/settings.toml"; launch h700
[ "$(cat "$root/config/settings.toml")" = "resolution = 2.0" ] && echo "ok   settings already there are kept" || { echo "FAIL settings changed"; failed=1; }
card h700; mkdir -p "$sd/pocket-native/games" "$sd/pocket-native/config"; echo "resolution = 1.5" > "$sd/pocket-native/config/settings.toml"
launch h700
ok "settings from before 0.7.0 are moved in" "resolution = 1.5" "$root/config/settings.toml"

card h700; rm -rf "$root/engine"
if launch h700; then echo "FAIL missing engine should fail"; failed=1; fi
ok "a missing engine is explained" "Missing:" "$log"
[ -f "$repo/src/res/h700.png" ] && [ -f "$repo/src/res/tg5040.png" ] && echo "ok   each platform has its message" || { echo "FAIL no message picture"; failed=1; }
mkdir "$work/show"; printf '#!/bin/sh\necho "shown $*"\n' > "$work/show/show2.elf"; chmod +x "$work/show/show2.elf"
launch h700 PATH="$work/show:$PATH" || true
ok "and shown on the screen" "shown --mode=simple --image=$pak/res/h700.png" "$log"

card h700; mkdir "$work/nobash"
for c in sh dirname basename mkdir chmod ln rm mv touch sleep cat sed awk grep head tail sync uname df readlink; do ln -s "$(command -v $c)" "$work/nobash/$c"; done
rm -rf "$root/engine/pocket-native"; printf '#!/bin/sh\nexit 0\n' > "$root/engine/run"
printf '#!/bin/sh\nexec %s "$@"\n' "$(command -v bash)" > "$pak/bin/bash"; chmod +x "$pak/bin/bash"
launch h700 PATH="$work/nobash" || true
[ -L "$links/bin/bash" ] && echo "ok   the pak's bash is used when the system has none" || { echo "FAIL pak bash"; failed=1; }
ok "a missing system bash is in the log" "pak/bin/bash, " "$log"

# TrimUI's /bin/bash is BusyBox's sh by that name
card tg5040; mkdir -p "$work/fakebash"; printf '#!/bin/sh\nunset BASH_VERSION\nexec env -u BASH_VERSION "%s" "$@"\n' "$(command -v dash || command -v sh)" > "$work/fakebash/bash"; chmod +x "$work/fakebash/bash"
printf '#!/bin/sh\nexec %s "$@"\n' "$(command -v bash)" > "$pak/bin/bash"; chmod +x "$pak/bin/bash"
if "$work/fakebash/bash" -c '[ -z "$BASH_VERSION" ]'; then
	launch tg5040 PATH="$work/fakebash:$PATH"
	ok "a bash that is really sh is passed over" "pak/bin/bash, " "$log"
	ok "and the app starts" "app exit status: 0" "$log"
fi

# engine/run ends with 0 whatever happens, so the log has to say it
card tg5040; mkdir -p "$sd/logs"; echo "the run before" > "$log"
mkdir -p "$root/saves/old"; echo "exit status 134" > "$root/saves/old/log.txt"; touch -t 202001010000 "$root/saves/old/log.txt"
cat > "$root/engine/pocket-native" <<'EOS'
#!/bin/sh
echo "could not initialize EGL for /dev/fb0"
echo "no gamepad found among \"Kari's AirPods\""
echo "a line with aa:bb:cc:dd:ee:ff and 192.168.1.20"
exit 139
EOS
launch tg5040
echo "wlan0: joined HomeNetwork" >> "$root/config/manage/log.txt"
ok "the pak's version is in the log" "pak v" "$log"
ok "a crash of the app is told" "app exit status: 139, crashed" "$log"
ok "with the engine's own words" "| could not initialize EGL" "$log"
for secret in Kari aa:bb 192.168; do no "the log leaves out $secret" "$secret" "$log"; done
no "a game's log from another run is left out" "game old" "$log"
ok "the log before is kept" "the run before" "$sd/logs/Pocket Native.prev.txt"
[ ! -e "$sd/logs/.pocket-native-started" ] && echo "ok   the marker is gone" || { echo "FAIL marker left"; failed=1; }
clean="$(sed -n '/^clean_log()/,/^}/p' "$repo/src/launch.sh")"
(eval "$clean"; printf 'kept\nexit status 1\nwlan0: joined HomeNetwork\n' > "$work/raw"; clean_log "$work/raw") > "$work/clean"
ok "clean_log keeps the engine's lines" "kept" "$work/clean"
no "clean_log stops at the kernel's log" "HomeNetwork" "$work/clean"

printf 'I: Bus=0005 Vendor=004c\nN: Name="Kari phone"\nH: Handlers=event7\n\nI: Bus=0019 Vendor=0001\nN: Name="ANBERNIC-keys"\nP: Phys=x\nU: Uniq=aa:bb\nH: Handlers=event1 js0\nB: ABS=3003f\n' > "$work/devices"
(eval "$(sed -n '/^log_inputs()/,/^}/p' "$repo/src/launch.sh" | sed "s#/proc/bus/input/devices#$work/devices#g")"; log_inputs) > "$work/inputs"
ok "the handheld's pad is named" 'input: Name="ANBERNIC-keys" Handlers=event1 js0' "$work/inputs"
no "a Bluetooth device isn't" "Kari" "$work/inputs"

# engine/run killed, the engine still there: nothing may be left behind
if [ -d /proc/self ]; then
	card tg5040
	printf '#!/bin/sh\necho "power $1"\n' > "$root/engine/power"
	cat > "$root/engine/run" <<'EOS'
#!/bin/bash
(exec -a "$(dirname "$0")/pocket-native" bash -c 'trap "" TERM; while true; do sleep 1; done') &
kill -9 $$
EOS
	launch tg5040
	ok "a killed engine/run is told" "engine/run ended with 137" "$log"
	ok "an engine left running is stopped" "left running by the engine, sent KILL" "$log"
	ok "the CPU and GPU speeds are put back" "power normal" "$log"
	ok "an app that never wrote a log is told" "wrote no log" "$log"
	sed -i.bak 's/^kill/mkdir -p "$(dirname "$0")\/..\/config\/manage"; echo hi > "$(dirname "$0")\/..\/config\/manage\/log.txt"; kill/' "$root/engine/run"
	launch tg5040
	ok "how an app ended isn't guessed" "app exit status: unknown" "$log"
	ok "free memory is logged" "memory, MB: MemTotal:" "$log"
	if grep -qlF "$root/engine/" /proc/[0-9]*/cmdline 2>/dev/null && pgrep -f "^$root/engine/" >/dev/null; then echo "FAIL engine left running"; failed=1; else echo "ok   and is gone"; fi
fi

# memory running out: the game is stopped, not the app
if [ -d /proc/self ]; then
	for left in 40 400; do
		card tg5040
		printf 'MemTotal: 996000 kB\nMemFree: 1000 kB\nMemAvailable: %s kB\n' $((left * 1024)) > "$work/meminfo"
		sed -i.bak "s#< /proc/meminfo#< '$work/meminfo'#" "$pak/launch.sh"
		cat > "$root/engine/pocket-native" <<EOS
#!/bin/sh
if [ "\$1" = --manage ]; then
	[ ! -f "$sd/once" ] || { echo "back in the app"; exit 0; }
	mkdir -p "$root/games/new"; touch "$sd/once"; sleep 3; echo $id > next; exit 4
fi
i=0; while [ \$i -lt 5 ]; do sleep 1; i=\$((i + 1)); done; echo "played on"
EOS
		launch tg5040
		if [ $left = 40 ]; then
			ok "short of memory, the game is stopped" "stopped the game: only 40 MB" "$log"
			no "and doesn't go on" "played on" "$game"
			ok "the log says it was killed" "game $id exit status: 137" "$log"
		else
			no "with enough memory it isn't" "stopped the game" "$log"
			ok "and plays on" "played on" "$game"
		fi
		ok "a game added meanwhile gets the driver's settings" "ShaderRecompileEnable=0" "$root/games/new/powervr.ini"
		ok "the app is left alone ($left MB)" "back in the app" "$root/config/manage/log.txt"
	done
fi

# a card that can't be written: exec with a failed redirection would end the
# shell without a word
card h700; touch "$sd/logs"
if launch h700; then echo "FAIL an unwritable card should fail"; failed=1; fi
ok "an unwritable card is explained" "Can't write to" "$links/log.txt"
exit $failed
