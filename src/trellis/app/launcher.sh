#!/usr/bin/env bash
# Checks the GPU and Hugging Face access, then starts the TRELLIS.2 web interface in Chrome.
export GSK_RENDERER=cairo
TITLE="TRELLIS.2"
PY=/opt/trellis/venv/bin/python
SERVER_MATCH="/opt/trellis/run_server.sh"
export GRADIO_SERVER_PORT=7860
URL="http://127.0.0.1:$GRADIO_SERVER_PORT"

# Only reachable from inside the session, with usage reporting off
export GRADIO_SERVER_NAME=127.0.0.1 GRADIO_ANALYTICS_ENABLED=False
export HF_HUB_DISABLE_TELEMETRY=1 DO_NOT_TRACK=1 DISABLE_TELEMETRY=1

if curl -s -o /dev/null "$URL"; then
    google-chrome-stable "$URL" > /dev/null 2>&1 &
    exit 0
fi
pgrep -f "$SERVER_MATCH" > /dev/null && exit 0

if [ -z "$SKIP_GPU_CHECK" ] && ! "$PY" -c "import sys, torch; sys.exit(not torch.cuda.is_available())" 2> /dev/null; then
    zenity --error --title "$TITLE" --width 460 --text "No NVIDIA GPU is available in this session.\n\nTRELLIS.2 needs one with at least 24 GB of memory.\n\nAssign a GPU to this workspace in Kasm, then start a new session."
    exit 1
fi

# Two of the models need the user's own Hugging Face access. The token stays in their profile.
until "$PY" /opt/trellis/hf_access.py check; do
    google-chrome-stable --start-maximized \
        https://huggingface.co/facebook/dinov3-vitl16-pretrain-lvd1689m \
        https://huggingface.co/briaai/RMBG-2.0 \
        https://huggingface.co/settings/tokens > /dev/null 2>&1 &
    # Chrome opens over the prompt, so keep the prompt in front
    (for _ in $(seq 20); do sleep 1; wmctrl -F -r "$TITLE" -b add,above; done) > /dev/null 2>&1 &
    TOKEN=$(zenity --entry --hide-text --title "$TITLE" --width 560 --text "TRELLIS.2 uses two models that need your own Hugging Face account:\n\n1. Request access to facebook/dinov3-vitl16-pretrain-lvd1689m\n2. Accept the terms of briaai/RMBG-2.0 (non-commercial use)\n3. Create a token with read access and paste it below\n\nThe pages are open in Chrome. DINOv3 access has to be approved, which can take a while.\nThe token is saved only in your Kasm profile.") || exit 0
    printf '%s' "$TOKEN" | "$PY" /opt/trellis/hf_access.py login
    unset TOKEN
done

xfce4-terminal --hold --title "TRELLIS.2 server" --command /opt/trellis/run_server.sh &
sleep 3

# Open the web interface once it answers
for _ in $(seq 7200); do
    if curl -s -o /dev/null "$URL"; then
        google-chrome-stable --start-maximized "$URL" > /dev/null 2>&1 &
        exit 0
    fi
    pgrep -f "$SERVER_MATCH" > /dev/null || exit 1
    sleep 1
done
