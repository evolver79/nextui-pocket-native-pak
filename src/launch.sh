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
TMP=/tmp/pocket-native

mkdir -p "$LOGS_PATH" "$TMP/bin" "$TMP/lib"
exec > "$LOGS_PATH/Pocket Native.txt" 2>&1
echo "platform $PLATFORM, device ${DEVICE:-unknown}"

if [ ! -f "$ROOT/engine/run" ]; then
	echo "Missing: $ROOT/engine/run. Copy the 'Pocket Native' folder to the root of the SD card."
	exit 1
fi

# engine/run needs bash, by that name: the system's, this pak's or the
# PortMaster pak's, the first that runs
if ! bash -c 'exit 0' 2>/dev/null; then
	found=""
	for dir in "$PAK_DIR/bin" "$SDCARD_PATH/Emus/$PLATFORM/PORTS.pak/bin"; do
		[ -f "$dir/bash" ] || continue
		chmod +x "$dir/bash" 2>/dev/null
		"$dir/bash" -c 'exit 0' || continue
		# only bash goes on PATH, not the rest of that folder
		ln -sf "$dir/bash" "$TMP/bin/bash"
		export PATH="$TMP/bin:$PATH"
		found=1
		break
	done
	[ -n "$found" ] || { echo "No working bash. Put one in $PAK_DIR/bin/bash."; exit 1; }
fi

case "$PLATFORM" in
	tg5040)
		# PowerVR takes no window for the framebuffer and can fault on Mali's
		export ZAKURO_FBDEV_NULL_WINDOW=1
		;;
	h700)
		# the same EGL and GLES libraries NextUI's own SDL uses, under the
		# names Pocket Native looks for first
		[ -e "$SDL_VIDEO_EGL_DRIVER" ] && ln -sf "$SDL_VIDEO_EGL_DRIVER" "$TMP/lib/libEGL.so.1"
		[ -e "$SDL_VIDEO_GL_DRIVER" ] && ln -sf "$SDL_VIDEO_GL_DRIVER" "$TMP/lib/libGLESv2.so.2"
		export LD_LIBRARY_PATH="$TMP/lib:$LD_LIBRARY_PATH"
		echo "EGL $SDL_VIDEO_EGL_DRIVER, GLES $SDL_VIDEO_GL_DRIVER"
		;;
esac

bash --version | head -n 1
bash "$ROOT/engine/run" manage
echo "engine/run ended with $?, the app's own log is in Pocket Native/config/manage/log.txt"
