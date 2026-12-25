#!/bin/sh
set -eu
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR/src"
BUILD="$DIR/build"
mkdir -p "$BUILD"

MOC="/usr/lib/qt6/moc"
QT_VER="$(pkg-config --modversion Qt6WaylandClient)"
QT_CFLAGS="$(pkg-config --cflags Qt6Quick Qt6Gui Qt6Qml Qt6WaylandClient Qt6DBus wayland-client)"
QT_PRIV="-I/usr/include/qt6/QtWaylandClient/${QT_VER} -I/usr/include/qt6/QtWaylandClient/${QT_VER}/QtWaylandClient -I/usr/include/qt6/QtWaylandGlobal/${QT_VER} -I/usr/include/qt6/QtWaylandGlobal/${QT_VER}/QtWaylandGlobal -I/usr/include/qt6/QtGui/${QT_VER} -I/usr/include/qt6/QtGui/${QT_VER}/QtGui -I/usr/include/qt6/QtCore/${QT_VER} -I/usr/include/qt6/QtCore/${QT_VER}/QtCore"
QT_LIBS="$(pkg-config --libs Qt6Quick Qt6Gui Qt6Qml Qt6WaylandClient Qt6DBus wayland-client)"

"$MOC" $QT_CFLAGS "$SRC/LayerShell.h" -o "$BUILD/moc_LayerShell.cpp"
"$MOC" $QT_CFLAGS "$SRC/Bridge.h" -o "$BUILD/moc_Bridge.cpp"

gcc -O2 -c "$DIR/wlr-layer-shell-unstable-v1-protocol.c" -o "$BUILD/wlr-layer-shell.o"
gcc -O2 -c "$DIR/xdg-shell-protocol.c" -o "$BUILD/xdg-shell.o"

g++ -std=c++17 -O2 -fPIC \
    $QT_CFLAGS $QT_PRIV \
    "$SRC/main.cpp" \
    "$SRC/LayerShell.cpp" \
    "$SRC/Bridge.cpp" \
    "$BUILD/moc_LayerShell.cpp" \
    "$BUILD/moc_Bridge.cpp" \
    "$BUILD/wlr-layer-shell.o" \
    "$BUILD/xdg-shell.o" \
    $QT_LIBS \
    -o "$DIR/p5r-phantom-shell"

echo "Built $DIR/p5r-phantom-shell successfully!"
