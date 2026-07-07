#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

PY=../python_standalone/venv/bin/python

echo "=== ComfyUI Update (Stable) ==="
"$PY" ./update.py ../ComfyUI/ --stable

if [ -f update_new.py ]; then
    mv -f update_new.py update.py
    echo "Updater got updated, running again..."
    "$PY" ./update.py ../ComfyUI/ --skip_self_update --stable
fi

echo "=== Stable Update Complete ==="

if [ "${1:-}" != "nopause" ]; then
    read -p "Press Enter to exit..."
fi
