#!/usr/bin/env bash
cd /opt/trellis/TRELLIS.2 || exit 1
echo "The first start downloads about 20 GB of models. Your browser opens when it is ready."
exec /opt/trellis/venv/bin/python /opt/trellis/run_app.py
