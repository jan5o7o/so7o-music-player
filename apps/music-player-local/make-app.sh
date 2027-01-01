#!/bin/sh
# Build So7o Music as an installable macOS app bundle + DMG/ZIP.
# Usage: apps/music-player-local/make-app.sh  (from anywhere)
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)
DIST="$SCRIPT_DIR/dist"
VERSION="0.2.1"
BUILD="1"
BIN_NAME="So7o Music"

# Two release variants share one app; they differ only in the bundled whisper model:
#   standard  — base.en q5_1 (~60 MB): fast, small download
#   bigger    — small.en q5_1 (~190 MB): noticeably better lyric transcription
VARIANT="${SO7O_VARIANT:-standard}"
case "$VARIANT" in
  standard|base) VARIANT="standard"; MODEL_DEFAULT="ggml-base.en-q5_1.bin"; VARIANT_LABEL="Standard"; SUFFIX=""; ARTIFACT_SUFFIX="" ;;
  bigger|biglyrics|better|lyrics|small) VARIANT="bigger"; MODEL_DEFAULT="ggml-small.en-q5_1.bin"; VARIANT_LABEL="Bigger Lyrics Model"; SUFFIX=" (Bigger Lyrics Model)"; ARTIFACT_SUFFIX="-BiggerLyricsModel" ;;
  *) echo "unknown SO7O_VARIANT '$VARIANT' (use standard or bigger)" >&2; exit 1 ;;
esac
APP="$DIST/So7o Music$SUFFIX.app"
DMG="$DIST/So7o-Music-$VERSION$ARTIFACT_SUFFIX.dmg"
ZIP="$DIST/So7o-Music-$VERSION$ARTIFACT_SUFFIX.zip"

# Keep the About view, package manifest and packaging version in sync.
if ! grep -q "version: \"$VERSION\"" "$SCRIPT_DIR/package.blood"; then
  echo "version mismatch: package.blood does not say $VERSION" >&2
  exit 1
fi
if ! grep -q "app_version: str = \"$VERSION\"" "$SCRIPT_DIR/src/main.blood"; then
  echo "version mismatch: src/main.blood app_version fallback does not say $VERSION" >&2
  exit 1
fi

export PATH="$HOME/.blood/bin:$PATH"

echo "==> release build ($VARIANT_LABEL)"
mkdir -p "$DIST"
rm -rf "$APP" "$DMG" "$ZIP"
(cd "$ROOT" && blood build music_player_local.main -o "$DIST/music-player-local-release-$VARIANT" --release)

echo "==> assemble bundle"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/omarchy" "$APP/Contents/Resources/backgrounds" "$APP/Contents/Resources/docs"
cp "$DIST/music-player-local-release-$VARIANT" "$APP/Contents/MacOS/$BIN_NAME"
chmod 755 "$APP/Contents/MacOS/$BIN_NAME"
rm -f "$DIST/music-player-local-release-$VARIANT"

# Bundled Omarchy backgrounds (every built-in Omarchy theme has multiple images).
cp -R "$SCRIPT_DIR/assets/omarchy/." "$APP/Contents/Resources/omarchy/"
# Five built-in default backgrounds, usable on any theme.
cp "$SCRIPT_DIR/assets/backgrounds/"*.jpg "$APP/Contents/Resources/backgrounds/"
cp "$SCRIPT_DIR/icons/LICENSE" "$APP/Contents/Resources/LICENSE-Lucide.txt"
cp "$SCRIPT_DIR/README.md" "$SCRIPT_DIR/DESIGN.md" "$SCRIPT_DIR/PRODUCT.md" "$APP/Contents/Resources/docs/"
if [ -f "$SCRIPT_DIR/tools/public/ATTRIBUTIONS.md" ]; then
  cp "$SCRIPT_DIR/tools/public/ATTRIBUTIONS.md" "$APP/Contents/Resources/docs/"
elif [ -f "$SCRIPT_DIR/../../ATTRIBUTIONS.md" ]; then
  cp "$SCRIPT_DIR/../../ATTRIBUTIONS.md" "$APP/Contents/Resources/docs/"
fi


echo "==> bundle whisper.cpp engine + model"
BIN_OUT="$APP/Contents/Resources/bin"
MODEL_OUT="$APP/Contents/Resources/models"
LIC_OUT="$APP/Contents/Resources/licenses"
mkdir -p "$BIN_OUT" "$MODEL_OUT" "$LIC_OUT"

# whisper-cli and its small dylib closure (whisper + ggml + libomp), default Homebrew prefixes.
WHISPER_CLI_SRC="${SO7O_WHISPER_CLI:-/opt/homebrew/opt/whisper.cpp/bin/whisper-cli}"
LIBWHISPER_SRC="${SO7O_LIBWHISPER:-/opt/homebrew/opt/whisper.cpp/lib/libwhisper.1.dylib}"
LIBGGML_SRC="${SO7O_LIBGGML:-/opt/homebrew/opt/ggml/lib/libggml.0.dylib}"
LIBGGML_BASE_SRC="${SO7O_LIBGGML_BASE:-/opt/homebrew/opt/ggml/lib/libggml-base.0.dylib}"
LIBOMP_SRC="${SO7O_LIBOMP:-/opt/homebrew/opt/libomp/lib/libomp.dylib}"
for f in "$WHISPER_CLI_SRC" "$LIBWHISPER_SRC" "$LIBGGML_SRC" "$LIBGGML_BASE_SRC" "$LIBOMP_SRC"; do
  if [ ! -e "$f" ]; then
    echo "missing STT build dependency: $f" >&2
    echo "Install with: brew install whisper-cpp ggml libomp  (or override SO7O_* env vars)" >&2
    exit 1
  fi
done
cp -L "$WHISPER_CLI_SRC" "$BIN_OUT/whisper-cli"
chmod 755 "$BIN_OUT/whisper-cli"
cp -L "$LIBWHISPER_SRC" "$BIN_OUT/libwhisper.1.dylib"
cp -L "$LIBGGML_SRC" "$BIN_OUT/libggml.0.dylib"
cp -L "$LIBGGML_BASE_SRC" "$BIN_OUT/libggml-base.0.dylib"
cp -L "$LIBOMP_SRC" "$BIN_OUT/libomp.dylib"
chmod 644 "$BIN_OUT/"*.dylib

# ggml loads its compute backends (Metal, CPU, BLAS) as dynamic plugins. Bundle them and
# point whisper-cli at this folder via GGML_BACKEND_PATH, otherwise it tries to load
# Homebrew's libexec plugins which pull a second libggml-base and crash.
BACKEND_DIR="${SO7O_GGML_BACKEND_DIR:-/opt/homebrew/opt/ggml/libexec}"
if [ ! -d "$BACKEND_DIR" ]; then
  echo "missing ggml backend directory: $BACKEND_DIR (set SO7O_GGML_BACKEND_DIR)" >&2
  exit 1
fi
for so in "$BACKEND_DIR"/libggml-*.so; do
  [ -e "$so" ] || continue
  cp -L "$so" "$BIN_OUT/"
  chmod 644 "$BIN_OUT/$(basename "$so")"
done

# Make every dylib/plugin self-contained inside Contents/Resources/bin via @loader_path.
for lib in "$BIN_OUT/"*.dylib "$BIN_OUT/"*.so; do
  install_name_tool -id "@loader_path/$(basename "$lib")" "$lib" 2>/dev/null || true
done
for target in "$BIN_OUT/whisper-cli" "$BIN_OUT/"*.dylib "$BIN_OUT/"*.so; do
  otool -L "$target" | tail -n +2 | awk '{print $1}' | while IFS= read -r dep; do
    base=$(basename "$dep")
    if [ -e "$BIN_OUT/$base" ] && [ "$dep" != "@loader_path/$base" ]; then
      install_name_tool -change "$dep" "@loader_path/$base" "$target" 2>/dev/null || true
    fi
  done
done
if otool -L "$BIN_OUT/whisper-cli" "$BIN_OUT/"*.dylib "$BIN_OUT/"*.so | grep -E '/opt/homebrew|@rpath/'; then
  echo "STT binaries still reference Homebrew/rpath libraries — patch failed" >&2
  exit 1
fi

# Re-sign every nested binary/plugin after install_name_tool/patch so macOS accepts them.
for f in "$BIN_OUT/whisper-cli" "$BIN_OUT/"*.dylib "$BIN_OUT/"*.so; do
  codesign --force --sign - "$f" >/dev/null
done

# ggml's backend loader searches the compile-time GGML_BACKEND_DIR before the executable
# directory. Neutralise that baked-in Homebrew path (same byte length) so whisper-cli loads
# the backend plugins bundled beside it (Contents/Resources/bin) instead of Homebrew's copies.
BACKEND_REAL=$(cd "$BACKEND_DIR" && pwd -P)
python3 - "$BIN_OUT/libggml.0.dylib" "$BACKEND_REAL" "$BACKEND_DIR" <<'PY'
import sys
path, old_a, old_b = sys.argv[1], sys.argv[2].encode(), sys.argv[3].encode()
dead = b"/nonexistent-ggml-backend-xxxx"
data = open(path, "rb").read()
found = False
for candidate in (old_a, old_b):
    if candidate in data:
        repl = dead[: len(candidate)].ljust(len(candidate), b"x")
        data = data.replace(candidate, repl)
        found = True
if found:
    open(path, "wb").write(data)
else:
    print("warning: ggml backend dir string not found in libggml.0.dylib", file=sys.stderr)
PY

# Variant model: prefer an existing local copy, else download it from Hugging Face.
MODEL_NAME="${SO7O_MODEL_NAME:-$MODEL_DEFAULT}"
SRC_MODEL="${SO7O_STT_MODEL:-}"
if [ -z "$SRC_MODEL" ]; then
  for d in "$HOME/.cache/so7o-music/models" "$HOME/Library/Application Support/So7o Music/models" "$SCRIPT_DIR/.stt-cache"; do
    if [ -f "$d/$MODEL_NAME" ]; then SRC_MODEL="$d/$MODEL_NAME"; break; fi
  done
fi
if [ -z "$SRC_MODEL" ]; then
  mkdir -p "$SCRIPT_DIR/.stt-cache"
  SRC_MODEL="$SCRIPT_DIR/.stt-cache/$MODEL_NAME"
  echo "downloading $MODEL_NAME ..."
  curl -fL --retry 3 "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/$MODEL_NAME" -o "$SRC_MODEL"
fi
cp "$SRC_MODEL" "$MODEL_OUT/$MODEL_NAME"

# Licenses for bundled third-party binaries, model and generated assets.
for pair in "whisper.cpp|/opt/homebrew/opt/whisper.cpp/LICENSE" "ggml|/opt/homebrew/opt/ggml/LICENSE" "libomp|/opt/homebrew/opt/libomp/LICENSE.TXT"; do
  name=${pair%%|*}; src=${pair#*|}
  if [ -f "$src" ]; then cp "$src" "$LIC_OUT/$name-LICENSE.txt"; fi
done
cp "$SCRIPT_DIR/assets/licenses/"*.txt "$LIC_OUT/"

echo "==> app icon"
ICON_PNG="$DIST/AppIcon-1024-$VARIANT.png"
rsvg-convert -w 1024 -h 1024 "$SCRIPT_DIR/assets/AppIcon.svg" -o "$ICON_PNG"
ICONSET="$DIST/AppIcon-$VARIANT.iconset"
mkdir -p "$ICONSET"
for spec in "16 16x16" "32 16x16@2x" "32 32x32" "64 32x32@2x" "128 128x128" "256 128x128@2x" "256 256x256" "512 256x256@2x" "512 512x512" "1024 512x512@2x"; do
  size=${spec% *}
  name=${spec#* }
  sips -z "$size" "$size" "$ICON_PNG" --out "$ICONSET/icon_$name.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET" "$ICON_PNG"

# Record the variant/model inside the bundle for About/Settings/inspection.
cat > "$APP/Contents/Resources/release-variant.txt" <<INFO
variant=$VARIANT
label=$VARIANT_LABEL
model=$MODEL_NAME
version=$VERSION
INFO

echo "==> Info.plist"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleDisplayName</key><string>So7o Music</string>
    <key>CFBundleName</key><string>So7o Music</string>
    <key>CFBundleExecutable</key><string>So7o Music</string>
    <key>CFBundleIdentifier</key><string>dev.so7o.music</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$BUILD</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.music</string>
    <key>LSMinimumSystemVersion</key><string>26.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSPrincipalClass</key><string>NSApplication</string>
</dict>
</plist>
PLIST
printf 'APPL????' > "$APP/Contents/PkgInfo"
plutil -lint "$APP/Contents/Info.plist"

echo "==> ad-hoc sign"
for f in "$BIN_OUT/whisper-cli" "$BIN_OUT/"*.dylib; do
  codesign --force --sign - "$f" >/dev/null
done
codesign --force --deep --sign - "$APP" >/dev/null
for f in "$APP/Contents/Resources/bin/"*; do codesign --force --sign - "$f" >/dev/null; codesign --verify --strict "$f" >/dev/null; done
codesign --force --deep --sign - "$APP" >/dev/null
codesign --verify --deep --strict "$APP"

echo "==> DMG + ZIP"
STAGE="$DIST/dmg-stage-$VARIANT"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/So7o Music.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -quiet -volname "So7o Music$SUFFIX" -srcfolder "$STAGE" -ov -format UDZO "$DMG"
rm -rf "$STAGE"
ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

echo ""
echo "Built ($VARIANT_LABEL, $MODEL_NAME):"
ls -lh "$DMG" "$ZIP"
echo "App bundle: $APP"
