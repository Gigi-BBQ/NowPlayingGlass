#!/usr/bin/env bash
# Builds the package in release mode and assembles build/NowPlayingGlass.app (ad hoc signature).
#
# Usage:
#   ./make-app.sh             # build the .app
#   ./make-app.sh --install   # build, then copy to ~/Applications
#   ./make-app.sh --run       # build, then launch
set -euo pipefail

cd "$(dirname "$0")"

NAME="NowPlayingGlass"
APP="build/${NAME}.app"

swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/$NAME" "$APP/Contents/MacOS/$NAME"
cp Resources/Info.plist "$APP/Contents/Info.plist"

# Ad hoc signature with a stable identifier (needed for SMAppService and permissions).
codesign --force --sign - --identifier "io.github.nowplayingglass" "$APP"

echo "✓ $APP"

for arg in "$@"; do
    case "$arg" in
        --install)
            mkdir -p "$HOME/Applications"
            rm -rf "$HOME/Applications/${NAME}.app"
            cp -R "$APP" "$HOME/Applications/"
            echo "✓ installed to ~/Applications/${NAME}.app"
            ;;
        --run)
            open "$APP"
            ;;
    esac
done
