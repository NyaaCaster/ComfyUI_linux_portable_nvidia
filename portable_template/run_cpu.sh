#!/usr/bin/env bash
# ComfyUI Linux Portable — CPU launcher
# Usage: bash run_cpu.sh [extra ComfyUI args]
cd "$(dirname "$0")"
exec ./python_standalone/venv/bin/python -s ComfyUI/main.py --cpu --disable-auto-launch --listen "$@"
