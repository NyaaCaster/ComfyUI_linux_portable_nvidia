#!/usr/bin/env bash
# ComfyUI Linux Portable — NVIDIA GPU + disable API nodes launcher
# Usage: bash advanced/run_nvidia_gpu_disable_api_nodes.sh [extra ComfyUI args]
cd "$(dirname "$0")/.."
exec ./python_standalone/venv/bin/python -s ComfyUI/main.py --disable-auto-launch --listen --disable-api-nodes "$@"
