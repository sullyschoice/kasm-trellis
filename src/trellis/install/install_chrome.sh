#!/usr/bin/env bash
# Installs Google Chrome as the default browser. The web interface opens in it.
set -ex

apt-get update
curl -fsSL --retry 5 -o /tmp/chrome.deb https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
apt-get install -y --no-install-recommends /tmp/chrome.deb
rm /tmp/chrome.deb

# Every Chrome command, menu entry and link handler goes through this path
rm /usr/bin/google-chrome-stable
cat > /usr/bin/google-chrome-stable <<'EOL'
#!/usr/bin/env bash
# Chrome's own sandbox can't run inside a Kasm container.

# A saved profile can hold a lock from a previous session
if ! pgrep -x chrome > /dev/null; then
    rm -f "$HOME"/.config/google-chrome/Singleton*
fi

exec /opt/google/chrome/google-chrome \
    --no-sandbox \
    --password-store=basic \
    --ignore-gpu-blocklist \
    --no-first-run \
    --disable-search-engine-choice-screen \
    "$@"
EOL
chmod 755 /usr/bin/google-chrome-stable

mkdir -p /etc/opt/chrome/policies/managed
cat > /etc/opt/chrome/policies/managed/default_managed_policy.json <<'EOL'
{"CommandLineFlagSecurityWarningsEnabled": false, "DefaultBrowserSettingEnabled": false, "PrivacySandboxPromptEnabled": false}
EOL

# Set system-wide so saved profiles get it too
cat > /etc/xdg/mimeapps.list <<'EOL'
[Default Applications]
x-scheme-handler/http=google-chrome.desktop
x-scheme-handler/https=google-chrome.desktop
text/html=google-chrome.desktop
application/xhtml+xml=google-chrome.desktop
EOL

install -m 755 /usr/share/applications/google-chrome.desktop $HOME/Desktop/google-chrome.desktop

apt-get clean
rm -rf /var/lib/apt/lists/*
