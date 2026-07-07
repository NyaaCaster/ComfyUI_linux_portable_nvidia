#!/usr/bin/env bash
# ComfyUI Linux Portable — NVIDIA GPU launcher
# Usage: bash run_nvidia_gpu.sh [extra ComfyUI args]
cd "$(dirname "$0")"
exec ./python_standalone/venv/bin/python -s ComfyUI/main.py --disable-auto-launch --listen "$@"
