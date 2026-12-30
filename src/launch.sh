#!/bin/sh
# Pocket Native for NextUI: tg5040 (TrimUI Brick, Brick Pro, Smart Pro) and
# h700 (Anbernic RG35XX/RG34XX/RG40XX families, RG CubeXX).
# Opens the Pocket Native app, which lists, starts and adds games.
# Expects the "Pocket Native" folder in the root of NextUI's SD card.

PAK_DIR="$(cd "$(dirname "$0")" && pwd)"
PLATFORM="${PLATFORM:-$(basename "$(dirname "$PAK_DIR")")}"
SDCARD_PATH="${SDCARD_PATH:-/mnt/SDCARD}"
LOGS_PATH="${LOGS_PATH:-$SDCARD_PATH/.userdata/$PLATFORM/logs}"
ROOT="$SDCARD_PATH/Pocket Native"
APP_LOG="$ROOT/config/manage/log.txt"
TMP="${TMPDIR:-/tmp}/pocket-native"
LOG="$LOGS_PATH/Pocket Native.txt"
# what is older than this is from another run. On the card, as FAT rounds times
# down to 2 seconds and a new log would look older than a file in /tmp
STARTED="$LOGS_PATH/.pocket-native-started"

# links from an earlier run may point at another card
rm -rf "$TMP"
mkdir -p "$TMP/bin" "$TMP/lib"
mkdir -p "$LOGS_PATH" 2>/dev/null
# the run before, as a failed one is often tried again before anyone looks
[ -s "$LOG" ] && mv -f "$LOG" "${LOG%.txt}.prev.txt" 2>/dev/null
# a redirection that fails on exec ends the shell, so it is tried in another
writable=1
( : > "$LOG" ) 2>/dev/null || { writable=""; LOG="$TMP/log.txt"; }
exec > "$LOG" 2>&1

# ---- the log ---------------------------------------------------------------
# Testers post it in public: no network names or addresses, no names of
# Bluetooth devices (often a person's), no raw kernel log.

first_line() { [ -f "$1" ] && head -n 1 "$1" 2>/dev/null; }

mem_available() { # in MB
	while read -r key value _; do
		[ "$key" = MemAvailable: ] && { echo $((value / 1024)); return; }
	done 2>/dev/null < /proc/meminfo
}

log_speeds() { # <when>
	line="speeds $1:"
	for f in /sys/devices/system/cpu/cpufreq/policy0/scaling_governor /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq /sys/class/devfreq/*gpu*/governor /sys/class/devfreq/*gpu*/min_freq; do
		[ -r "$f" ] && line="$line ${f##*/}=$(cat "$f" 2>/dev/null)"
	done
	echo "$line"
}

# where a library is, in the order the loader looks
log_library() {
	old_ifs="$IFS"; IFS=:
	for dir in $LD_LIBRARY_PATH /lib /usr/lib /lib/aarch64-linux-gnu /usr/lib/aarch64-linux-gnu; do
		if [ -n "$dir" ] && [ -e "$dir/$1" ]; then
			IFS="$old_ifs"
			echo "library $1: $dir/$1 -> $(readlink -f "$dir/$1" 2>/dev/null)"
			return
		fi
	done
	IFS="$old_ifs"
	echo "library $1: not found"
}

log_inputs() {
	[ -r /proc/bus/input/devices ] || { echo "input: no /proc/bus/input/devices"; return; }
	awk '/^I:/ { bluetooth = /Bus=0005/ }
		/^N:/ { name = bluetooth ? "Name=(a Bluetooth device)" : substr($0, 4) }
		/^H:/ { sub(/^H: /, ""); print "input: " name " " $0 }
		/^B: ABS=/ { print "input:   " substr($0, 4) }' /proc/bus/input/devices
}

log_system() {
	echo "pak $(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$PAK_DIR/pak.json" 2>/dev/null), Pocket Native $(first_line "$ROOT/engine/VERSION"), $(first_line "$SDCARD_PATH/.system/version.txt")"
	echo "platform $PLATFORM, device ${DEVICE:-unknown}, firmware $(first_line /etc/version), kernel $(uname -rm)"
	for f in /lib/libc.so.6 /lib/aarch64-linux-gnu/libc.so.6 /lib64/libc.so.6; do
		[ -f "$f" ] && { "$f" 2>/dev/null | head -n 1; break; }
	done
	card="$(cd "$SDCARD_PATH" 2>/dev/null && pwd -P)"
	[ -r /proc/mounts ] && awk -v at="$card" '$2 == at { print "card: " $3 " " $4 }' /proc/mounts
	df -k "$SDCARD_PATH" 2>/dev/null | awk 'END { print "card: " int($(NF - 2) / 1024) " MB free" }'
	[ -r /proc/meminfo ] && awk '/^(MemTotal|MemAvailable|SwapTotal|SwapFree):/ { line = line " " $1 int($2 / 1024) } END { print "memory, MB:" line }' /proc/meminfo
	line="screen:"
	for f in name modes virtual_size bits_per_pixel stride rotate; do
		[ -r "/sys/class/graphics/fb0/$f" ] && line="$line $f=$(head -n 1 "/sys/class/graphics/fb0/$f" 2>/dev/null)"
	done
	for f in /dev/fb0 /dev/dri/card0 /dev/mali0 /dev/pvrsrvkm; do
		[ -e "$f" ] && line="$line $f"
	done
	echo "$line"
	log_inputs
	log_speeds before
	# what engine/run uses
	for f in awk cmp cut dmesg grep id pgrep sha256sum stat tail; do
		command -v "$f" >/dev/null || echo "tool $f: not found"
	done
}

# a log of the engine's without what is personal: from "exit status" on it is
# the kernel's log, which can name networks
clean_log() { # <file>
	sed -e '/^exit status/,$d' "$1" | grep -viE 'wireless|UDS|download play' |
		sed -e 's/\(no gamepad found\) among.*/\1/' \
			-e 's/[0-9A-Fa-f][0-9A-Fa-f]\(:[0-9A-Fa-f][0-9A-Fa-f]\)\{5\}/(address)/g' \
			-e 's/[0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}\.[0-9]\{1,3\}/(address)/g'
}

# engine/run always ends with 0. What became of the app or a game is in its
# own log, whose last "exit status" line is there only when it wasn't 0
report() { # <what> <its log>
	status="$(sed -n 's/^exit status //p' "$2" | tail -n 1)"
	# the line is engine/run's, so without one that was killed nothing is known
	[ -z "$status" ] && [ "$ended" != 0 ] && status="unknown"
	case "$status" in
		"") meaning="" status=0 ;;
		126|127) meaning=", could not be started" ;;
		134) meaning=", aborted" ;;
		137) meaning=", killed, most often as memory ran out" ;;
		135|139) meaning=", crashed" ;;
		*) meaning="" ;;
	esac
	echo "$1 exit status: $status$meaning"
	grep 'is damaged' "$2"
	if [ "$status" = 0 ]; then
		clean_log "$2" | grep -E 'screens go|EGL|drawing with|buttons from|no gamepad|no libasound|could not' | head -n 15
	else
		clean_log "$2" | tail -n 40
	fi | sed 's/^/  | /'
}

# PowerVR's driver compiles shaders over again in the background, to make them
# faster. While it does, the memory it no longer uses stays taken: a Brick was
# out of it within a minute or two. The driver reads its settings from the
# folder a program runs in, for a game its own. One that is there is left alone
powervr_settings() {
	for dir in "$ROOT"/games/*/; do
		[ -d "$dir" ] && [ ! -e "${dir}powervr.ini" ] || continue
		printf '[default]\nShaderRecompileEnable=0\n' 2>/dev/null > "${dir}powervr.ini"
	done
}

# h700: start below the 3DS's own resolution, the engine's default. Only
# until the app has saved settings: from then on it is the player's. The engine
# fills in the rest. Not when it has settings from before 0.7.0 to move here,
# as it leaves those where they are once there is a file
first_settings() {
	file="$ROOT/config/settings.toml"
	[ ! -e "$file" ] && [ ! -d "$ROOT/pocket-native" ] && [ ! -d "$SDCARD_PATH/pocket-native" ] || return 0
	mkdir -p "$ROOT/config" 2>/dev/null
	echo 'resolution = 0.75' 2>/dev/null > "$file" && echo "first settings: resolution 0.75"
}

# h700: the default sound device there is the hardware itself, which doesn't
# play at the 3DS's 32728 Hz, so the engine went without sound. The same device,
# with its rate converted, for the engine only. A Bluetooth or USB device NextUI
# has set up comes last, and so before this
sound_settings() {
	base="${ALSA_BASE:-/usr/share/alsa/alsa.conf}" system="${ASOUND_CONF:-/etc/asound.conf}"
	[ -f "$base" ] || return 0
	grep -q '^pcm\.!default' "$system" 2>/dev/null || return 0
	{
		sed 's/^pcm\.!default/pcm.pocket_native/' "$system"
		printf '\npcm.!default {\n\ttype plug\n\tslave.pcm "pocket_native"\n}\n'
	} > "$TMP/asound.conf"
	printf '<%s>\n@hooks.1 {\n\tfunc load\n\tfiles [ "%s" "~/.asoundrc" ]\n\terrors false\n}\n' "$base" "$TMP/asound.conf" > "$TMP/alsa.conf"
	export ALSA_CONFIG_PATH="$TMP/alsa.conf"
	echo "sound: rate converted"
}

# the game, or the app's shader building, but not the app itself, which
# engine/run goes back to
stop_game() {
	for f in /proc/[0-9]*/comm; do
		{ read -r name < "$f"; } 2>/dev/null || continue
		[ "$name" = pocket-native ] || continue
		case "$(tr '\0' ' ' < "${f%comm}cmdline" 2>/dev/null)" in
			*" --manage "*) ;;
			*"$ROOT/engine/pocket-native "*) f="${f#/proc/}"; kill -KILL "${f%/comm}" 2>/dev/null && return 0 ;;
		esac
	done
	return 1
}

# below this many MB left the game is stopped. A Brick locked up with 168 MB
# left and falling some 65 a second, and played on, with hitches, at 51
MEM_STOP=64

# in the background: which graphics libraries the engine has loaded, and memory
# as it goes down. Written to the card early on, as a hang ends in a power off.
# Stops the game before the whole device locks up for want of memory
watch_engine() { # <this shell's pid>
	loaded="" lowest="" tick=0
	while kill -0 "$1" 2>/dev/null; do
		tick=$((tick + 1))
		if [ $tick -le 20 ]; then
			for f in /proc/[0-9]*/comm; do
				{ read -r name < "$f"; } 2>/dev/null || continue
				[ "$name" = pocket-native ] || continue
				now="$(awk 'tolower($6) ~ /egl|gles|mali|gbm|pvr|img|srv_um/ && !seen[$6]++ { printf " %s", $6 }' "${f%comm}maps" 2>/dev/null)"
				[ -n "$now" ] && [ "$now" != "$loaded" ] && { loaded="$now"; echo "graphics libraries in use:$now"; }
			done
		fi
		# a game added just now
		[ "$PLATFORM" = tg5040 ] && powervr_settings
		mem="$(mem_available)"
		if [ -n "$mem" ] && [ "$mem" -lt "$MEM_STOP" ] && stop_game; then
			echo "stopped the game: only $mem MB of memory left"
			sync
			sleep 3
		fi
		if [ -n "$mem" ] && { [ -z "$lowest" ] || [ "$mem" -lt $((lowest - 50)) ]; }; then
			lowest="$mem"
			echo "memory available: $mem MB"
		fi
		case $tick in 2|8|20) sync ;; esac
		sleep 1 >/dev/null 2>&1
	done
}

# on the screen, with NextUI's own tool, as the log is the last place anyone
# looks. It draws only one line of text itself, so the text is a picture
missing_message() {
	command -v show2.elf >/dev/null || return 0
	show2.elf --mode=simple --image="$PAK_DIR/res/$PLATFORM.png" --timeout=20 &
	shown=$!
	# one that doesn't know --timeout would stay
	i=0
	while [ $i -lt 23 ] && kill -0 $shown 2>/dev/null; do i=$((i + 1)); sleep 1; done
	kill $shown 2>/dev/null
}

# ---- leaving the device as it was ------------------------------------------

watcher=""
finish() {
	trap - EXIT
	[ -n "$watcher" ] && kill "$watcher" 2>/dev/null
	# a killed app can leave the compilers it started, and a killed engine/run
	# the app, over NextUI's screen
	for signal in TERM KILL; do
		left=""
		for f in $(grep -lF "$ROOT/engine/" /proc/[0-9]*/cmdline 2>/dev/null); do
			f="${f#/proc/}"
			kill -s $signal "${f%/cmdline}" 2>/dev/null && left=1
		done
		[ -n "$left" ] || break
		echo "left running by the engine, sent $signal"
		sleep 1
	done
	# engine/run does this too, unless it was killed. NextUI resets the CPU
	# itself but on tg5040 not the GPU. Does nothing when nothing was changed
	[ -f "$ROOT/engine/power" ] && sh "$ROOT/engine/power" normal
	log_speeds after
	rm -f "$STARTED"
	sync
}
trap finish EXIT
trap 'exit 143' HUP INT TERM

log_system

if [ -z "$writable" ]; then
	echo "Can't write to $LOGS_PATH: the SD card is full or read-only. Check it on a computer."
	exit 1
fi
if [ ! -f "$ROOT/engine/run" ]; then
	echo "Missing: $ROOT/engine/run. Copy the 'Pocket Native' folder to the root of the SD card."
	[ -f "$ROOT/migration.txt" ] && echo "Pocket Native moved files, see Pocket Native/migration.txt."
	missing_message
	exit 1
fi

# engine/run needs bash, by that name: the system's, this pak's or the
# PortMaster pak's, the first that is one. TrimUI's /bin/bash is BusyBox's sh,
# which stops at engine/migrate's shopt
is_bash() { "$1" -c '[ -n "$BASH_VERSION" ]'; }
if ! is_bash bash; then
	found=""
	for dir in "$PAK_DIR/bin" "$SDCARD_PATH/Emus/$PLATFORM/PORTS.pak/bin"; do
		[ -f "$dir/bash" ] || continue
		chmod +x "$dir/bash" 2>/dev/null
		is_bash "$dir/bash" || { echo "does not run: $dir/bash"; continue; }
		# only bash goes on PATH, not the rest of that folder
		ln -sf "$dir/bash" "$TMP/bin/bash"
		export PATH="$TMP/bin:$PATH"
		found=1
		break
	done
	[ -n "$found" ] || { echo "No working bash. Put one in $PAK_DIR/bin/bash."; exit 1; }
fi
used="$(command -v bash)"
echo "bash: $(readlink -f "$used" 2>/dev/null || echo "$used"), $(bash -c 'echo "$BASH_VERSION"')"

# larger menu text, in engines that have it; the others ignore this
export ZAKURO_LARGE_TEXT=1
case "$PLATFORM" in
	tg5040)
		# PowerVR takes no window for the framebuffer and can fault on Mali's
		export ZAKURO_FBDEV_NULL_WINDOW=1
		powervr_settings
		# PowerVR's driver keeps much of what each shader took: keep fewer. The
		# engine does so by itself only on Panfrost
		export ZAKURO_LOW_RAM=1
		;;
	h700)
		first_settings
		sound_settings
		# the same EGL and GLES libraries NextUI's own SDL uses, under the
		# names Pocket Native looks for first
		[ -e "$SDL_VIDEO_EGL_DRIVER" ] && ln -sf "$SDL_VIDEO_EGL_DRIVER" "$TMP/lib/libEGL.so.1"
		[ -e "$SDL_VIDEO_GL_DRIVER" ] && ln -sf "$SDL_VIDEO_GL_DRIVER" "$TMP/lib/libGLESv2.so.2"
		export LD_LIBRARY_PATH="$TMP/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
		;;
esac
for name in libEGL.so.1 libEGL.so libGLESv2.so.2 libGLESv2.so libasound.so.2 libgcc_s.so.1; do
	log_library "$name"
done

# on the card before the engine starts: a hang there would take it along
sync
touch "$STARTED"
watch_engine $$ &
watcher=$!
bash "$ROOT/engine/run" manage
ended=$?
echo "engine/run ended with $ended"
kill "$watcher" 2>/dev/null
watcher=""

if [ -f "$APP_LOG" ] && [ ! "$APP_LOG" -ot "$STARTED" ]; then
	report "app" "$APP_LOG"
else
	echo "app: it wrote no log in this run, so it never started"
fi
for f in "$ROOT"/saves/*/log.txt; do
	[ -f "$f" ] && [ ! "$f" -ot "$STARTED" ] || continue
	id="${f%/log.txt}"
	report "game ${id##*/}" "$f"
done
echo "memory available at the end: $(mem_available) MB"
dmesg 2>/dev/null | grep -iE 'out of memory|killed process|pocket-native' | tail -n 5 | sed 's/^/kernel: /'
