#!/usr/bin/env bash
# Runtime libraries and desktop shortcut for TRELLIS.2
set -ex

apt-get update
apt-get install -y --no-install-recommends \
        ca-certificates curl iproute2 libegl1 libgl1 libglib2.0-0 libgomp1 xfce4-terminal zenity

cat > /usr/share/applications/trellis.desktop <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=TRELLIS.2
Comment=Turn an image into a 3D model
Exec=/opt/trellis/launcher.sh
Icon=applications-graphics
Terminal=false
Categories=Graphics;3DGraphics;
DESKTOP
mkdir -p $HOME/Desktop
install -m 755 /usr/share/applications/trellis.desktop $HOME/Desktop/trellis.desktop

apt-get clean
rm -rf /var/lib/apt/lists/*
