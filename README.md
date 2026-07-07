# ComfyUI Linux Portable (NVIDIA GPU)

[![Build & Release](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/actions/workflows/build-release.yml/badge.svg)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/actions/workflows/build-release.yml)
[![Latest Release](https://img.shields.io/github/v/release/NyaaCaster/ComfyUI_linux_portable_nvidia)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/NyaaCaster/ComfyUI_linux_portable_nvidia/total)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases)
[![License](https://img.shields.io/github/license/NyaaCaster/ComfyUI_linux_portable_nvidia)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Linux%20x86__64-informational)](#system-requirements)
[![CUDA](https://img.shields.io/badge/CUDA-13.0-76B900?logo=nvidia&logoColor=white)](#technical-stack)
[![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)](#technical-stack)
[![PyTorch](https://img.shields.io/badge/PyTorch-2.12.0%2Bcu130-EE4C2C?logo=pytorch&logoColor=white)](#technical-stack)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows/build-release.yml)

**English** | [简体中文](README_CN.md)

One-click launch, fully relocatable, git-updatable ComfyUI Linux portable build. Designed for **NVIDIA GPU (CUDA 13.0+)** users. No system-level Python / pip / conda required.

## Quick Start

1. Download `ComfyUI_linux_portable_nvidia.7z` from [Releases](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases)
2. Extract: `7z x ComfyUI_linux_portable_nvidia.7z`
3. Run: `cd ComfyUI_linux_portable && bash run_nvidia_gpu.sh`
4. Open `http://localhost:8188` in your browser

## Launch Modes

| Script | Purpose |
|---|---|
| `run_nvidia_gpu.sh` | NVIDIA GPU standard launch (default) |
| `run_cpu.sh` | CPU-only mode |
| `run_nvidia_gpu_fast_fp16_accumulation.sh` | GPU + fast FP16 accumulation |
| `advanced/run_nvidia_gpu_disable_api_nodes.sh` | GPU + disable API nodes |

All scripts add `--listen` (allow LAN access) and `--disable-auto-launch` (no auto browser open) by default. To change the port, append the flag: `bash run_nvidia_gpu.sh --port 1234`.

## Updating

| Script | Description |
|---|---|
| `update/update_comfyui.sh` | Update ComfyUI to latest master |
| `update/update_comfyui_stable.sh` | Update ComfyUI to latest stable release |
| `update/update_comfyui_and_python_dependencies.sh` | Update ComfyUI + PyTorch + all deps |

## Trimmed Build

Releases ship a **trimmed build** (<2GB, to fit GitHub release asset limits). The following components are trimmed (none are in the torch DT_NEEDED dependency chain):

| Component | Purpose | Impact |
|---|---|---|
| `nvidia/nvshmem` | Multi-GPU shared memory | Multi-GPU only |
| `libnvrtc.alt.so` | Alternate JIT compiler | Not needed (main kept) |
| `libcusolverMg.so` | Multi-GPU solver | Multi-GPU only |
| `libnvperf_*` | Performance profiling | Dev/debug only |
| cuDNN precompiled engines | Pre-built DNN kernels | First run JIT-compiles (<1 min) |
| Workflow template media | Pre-loaded templates | Download on demand |
| `torch/include`, `*.a`, `*.pyi`, `tests/` | Dev headers & artifacts | Runtime not needed |

**Kept by default** (torch DT_NEEDED hard dependencies):
- `nvidia/nccl` — `libnccl.so.2`
- `nvidia/cusparselt` — `libcusparseLt.so.0`

**Single-GPU inference users are unaffected.** To restore the trimmed library, run:

```bash
bash restore_full_cuda_libs.sh
```

## Building a Full Build (Local)

To build an untrimmed portable locally:

```bash
git clone https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia.git
cd ComfyUI_linux_portable_nvidia
bash scripts/build.sh --full --pack
```

## Technical Stack

| Component | Version |
|---|---|
| ComfyUI | v0.27.0 |
| Python | 3.13 (python-build-standalone) |
| PyTorch | 2.12.0+cu130 |
| torchvision | 0.27.0+cu130 |
| torchaudio | 2.11.0+cu130 |
| CUDA | 13.0 |

## System Requirements

- Linux x86_64 (glibc >= 2.35)
- NVIDIA GPU + driver (CUDA 13.0 recommended; CUDA 12.x drivers also compatible)
- ~7GB disk space (unpacked)

## Portability

The entire directory can be **renamed**, **moved to any path**, or **copied to external storage**. All scripts and the venv use relative paths and do not depend on installation location.

## Relation to Official Windows Portable

This project mirrors the [ComfyUI official Windows portable](https://github.com/comfyanonymous/ComfyUI), providing a Linux counterpart. Torch/CUDA versions are aligned with the official Windows build.

## License

Build scripts in this repository are licensed under [GPL-3.0](LICENSE). ComfyUI and its dependencies follow their respective licenses.

## Acknowledgements

- [ComfyUI](https://github.com/comfyanonymous/ComfyUI)
- [PyTorch](https://pytorch.org/)
- [python-build-standalone](https://github.com/astral-sh/python-build-standalone)
- [uv](https://github.com/astral-sh/uv)
