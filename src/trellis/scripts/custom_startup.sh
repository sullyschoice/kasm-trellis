#!/usr/bin/env bash
/usr/bin/filter_ready
/usr/bin/desktop_ready
if [ -z "$DISABLE_CUSTOM_STARTUP" ]; then
    /opt/trellis/launcher.sh
fi
# Kasm restarts this script when it exits. The app can be reopened from the desktop shortcut.
sleep infinity
