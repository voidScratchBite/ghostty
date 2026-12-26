#!/bin/sh

echo "Cleanup local terminfo folder"
rm -rf ~/.local/share/terminfo
rm./tmp_termtype

echo "Starting build"
PKG_CONFIG_PATH=/usr/pkg/lib/pkgconfig:/usr/X11R7/lib/pkgconfig \
zig build \
-p "$HOME/.local" \
-Doptimize=ReleaseFast \
-fsys=fontconfig \
-fno-sys=gtk4-layer-shell \
-Dapp-runtime=gtk \
-Dgtk-wayland=false \
-Demit-exe=true \
-Dgtk-x11=true \
-Demit-terminfo=true \
-Demit-termcap=true  \
--search-prefix /usr/pkg \
--search-prefix /usr/X11R7

for TERMTYPE in $(find /usr/pkg/share/terminfo/ -type f |sort |uniq)
do
	infocmp $(basename "$TERMTYPE") >> tmp_termtype
done

cat zig-out/share/terminfo/ghostty.terminfo >> tmp_termtype

echo "Removing installed terminfo"
rm -rf ~/.local/share/terminfo

echo "Install terminfo to ~/.local/share/terminfo"
tic -x -o ~/.local/share/terminfo ./tmp_termtype
