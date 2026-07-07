#!/usr/bin/env bash
# ComfyUI Linux Portable — NVIDIA GPU + fast FP16 accumulation launcher
# Usage: bash run_nvidia_gpu_fast_fp16_accumulation.sh [extra ComfyUI args]
cd "$(dirname "$0")"
exec ./python_standalone/venv/bin/python -s ComfyUI/main.py --disable-auto-launch --listen --fast fp16_accumulation "$@"
