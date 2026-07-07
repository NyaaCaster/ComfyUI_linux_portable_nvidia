# ComfyUI Linux 便携版（NVIDIA GPU）

[![Build & Release](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/actions/workflows/build-release.yml/badge.svg)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/actions/workflows/build-release.yml)
[![Latest Release](https://img.shields.io/github/v/release/NyaaCaster/ComfyUI_linux_portable_nvidia)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/NyaaCaster/ComfyUI_linux_portable_nvidia/total)](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases)
[![License](https://img.shields.io/github/license/NyaaCaster/ComfyUI_linux_portable_nvidia)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-Linux%20x86__64-informational)](#系统要求)
[![CUDA](https://img.shields.io/badge/CUDA-13.0-76B900?logo=nvidia&logoColor=white)](#技术栈)
[![Python](https://img.shields.io/badge/Python-3.13-3776AB?logo=python&logoColor=white)](#技术栈)
[![PyTorch](https://img.shields.io/badge/PyTorch-2.12.0%2Bcu130-EE4C2C?logo=pytorch&logoColor=white)](#技术栈)
[![GitHub Actions](https://img.shields.io/badge/CI-GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)](.github/workflows/build-release.yml)

[English](README.md) | **简体中文**

一键启动、可整体移动、可用 git 更新的 ComfyUI Linux 便携版。面向 **NVIDIA GPU（CUDA 13.0+）** 用户，无需系统级 Python / pip / conda。

## 快速开始

1. 从 [Releases](https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia/releases) 下载 `ComfyUI_linux_portable_nvidia.7z`
2. 解压：`7z x ComfyUI_linux_portable_nvidia.7z`
3. 运行：`cd ComfyUI_linux_portable && bash run_nvidia_gpu.sh`
4. 在浏览器打开 `http://localhost:8188`

## 启动方式

| 脚本 | 用途 |
|---|---|
| `run_nvidia_gpu.sh` | NVIDIA GPU 标准启动（默认） |
| `run_cpu.sh` | 纯 CPU 模式 |
| `run_nvidia_gpu_fast_fp16_accumulation.sh` | GPU + 快速 FP16 累加 |
| `advanced/run_nvidia_gpu_disable_api_nodes.sh` | GPU + 禁用 API 节点 |

所有脚本默认附带 `--listen`（允许局域网访问）和 `--disable-auto-launch`（不自动打开浏览器）。如需修改端口，追加参数即可：`bash run_nvidia_gpu.sh --port 1234`。

## 更新

| 脚本 | 说明 |
|---|---|
| `update/update_comfyui.sh` | 将 ComfyUI 更新到最新 master |
| `update/update_comfyui_stable.sh` | 将 ComfyUI 更新到最新稳定版 |
| `update/update_comfyui_and_python_dependencies.sh` | 更新 ComfyUI + PyTorch + 全部依赖 |

## 裁剪构建

Releases 发布的是**裁剪构建**（<2GB，以适配 GitHub release 资产体积上限）。以下组件被裁剪（均不在 torch DT_NEEDED 依赖链中）：

| 组件 | 用途 | 影响 |
|---|---|---|
| `nvidia/nvshmem` | 多 GPU 共享内存 | 仅多 GPU 需要 |
| `libnvrtc.alt.so` | 备用 JIT 编译器 | 无需（主库保留） |
| `libcusolverMg.so` | 多 GPU 求解器 | 仅多 GPU 需要 |
| `libnvperf_*` | 性能分析 | 仅开发/调试需要 |
| cuDNN 预编译引擎 | 预构建 DNN 内核 | 首次运行 JIT 编译（<1 分钟） |
| 工作流模板媒体 | 预置模板素材 | 按需下载 |
| `torch/include`、`*.a`、`*.pyi`、`tests/` | 开发头文件与产物 | 运行时无需 |

**默认保留**（torch DT_NEEDED 硬依赖）：
- `nvidia/nccl` — `libnccl.so.2`
- `nvidia/cusparselt` — `libcusparseLt.so.0`

**单 GPU 推理用户不受任何影响。** 如需恢复被裁剪的库，运行：

```bash
bash restore_full_cuda_libs.sh
```

## 本地构建完整版

如需在本地构建未裁剪的便携版：

```bash
git clone https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia.git
cd ComfyUI_linux_portable_nvidia
bash scripts/build.sh --full --pack
```

## 技术栈

| 组件 | 版本 |
|---|---|
| ComfyUI | v0.27.0 |
| Python | 3.13（python-build-standalone） |
| PyTorch | 2.12.0+cu130 |
| torchvision | 0.27.0+cu130 |
| torchaudio | 2.11.0+cu130 |
| CUDA | 13.0 |

## 系统要求

- Linux x86_64（glibc >= 2.35）
- NVIDIA GPU + 驱动（推荐 CUDA 13.0；CUDA 12.x 驱动亦兼容）
- 约 7GB 磁盘空间（解压后）

## 便携性

整个目录可被**改名**、**移动到任意路径**，或**复制到外部存储**。所有脚本与 venv 均使用相对路径，不依赖安装位置。

## 与官方 Windows 便携版的关系

本项目对标 [ComfyUI 官方 Windows 便携版](https://github.com/comfyanonymous/ComfyUI)，提供其 Linux 对应版本。torch/CUDA 版本与官方 Windows 构建保持对齐。

## 许可证

本仓库的构建脚本采用 [GPL-3.0](LICENSE) 许可。ComfyUI 及其依赖遵循各自的许可证。

## 致谢

- [ComfyUI](https://github.com/comfyanonymous/ComfyUI)
- [PyTorch](https://pytorch.org/)
- [python-build-standalone](https://github.com/astral-sh/python-build-standalone)
- [uv](https://github.com/astral-sh/uv)
