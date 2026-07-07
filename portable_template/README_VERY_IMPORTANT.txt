================================================================================
  ComfyUI Linux Portable (NVIDIA GPU) — Important Notes
================================================================================

[Quick Start]

  1. Ensure run scripts are executable (they should be already):
     chmod +x run_nvidia_gpu.sh

  2. Launch ComfyUI:
     bash run_nvidia_gpu.sh

  3. Open your browser at http://localhost:8188

  Other launch modes:
    - CPU only:            bash run_cpu.sh
    - Fast FP16 accumulate: bash run_nvidia_gpu_fast_fp16_accumulation.sh
    - Disable API nodes:   bash advanced/run_nvidia_gpu_disable_api_nodes.sh

  Launch flags explained:
    --listen               Allow access from other devices on LAN (enabled by default)
    --disable-auto-launch  Do not auto-open browser (more stable on headless servers)
    --port defaults to 8188. To change, append the flag:
                           bash run_nvidia_gpu.sh --port 1234

[Updating ComfyUI]

  - Update to latest master:  bash update/update_comfyui.sh
  - Update to latest stable:  bash update/update_comfyui_stable.sh
  - Update everything:        bash update/update_comfyui_and_python_dependencies.sh

[About the Trimmed Build]

  This portable build trims certain components to keep the download under 2GB.
  Trimmed components (none are in the torch DT_NEEDED chain):

    CUT  nvidia/nvshmem       — multi-GPU shared memory (~78MB unpacked)
    CUT  libnvrtc.alt.so      — alternate JIT compiler (~109MB unpacked)
    CUT  libcusolverMg.so     — multi-GPU solver (~100MB unpacked)
    CUT  libnvperf_host/alt   — profiling libraries (~36MB unpacked)
    CUT  cuDNN precompiled    — first run JIT-compiles (<1 min) (~235MB unpacked)
    CUT  workflow templates   — pre-loaded template media (~370MB unpacked)

  Kept by default (torch DT_NEEDED — cannot be removed):
    KEPT  nvidia/nccl          — libnccl.so.2
    KEPT  nvidia/cusparselt    — libcusparseLt.so.0
    KEPT  nvidia/nvshmem       — (kept since build #4; transitive DT_NEEDED)

  Single-GPU inference is unaffected. To restore trimmed libraries:
    bash restore_full_cuda_libs.sh
  (only restores nvidia-nvshmem)

[Portability]

  The entire directory can be renamed, moved to any path, or copied to
  external storage. All scripts and the venv use relative paths and do
  not depend on the install location.

[System Requirements]

  - Linux x86_64 (glibc >= 2.35)
  - NVIDIA GPU + driver (CUDA >= 13.0 recommended)
  - No system-level Python / pip / conda required

[Model Downloads]

  On first launch, ComfyUI will auto-download required models into
  ComfyUI/models/. If you already have model files elsewhere, edit
  extra_model_paths.yaml to configure shared paths.

[Technical Stack]

  - Python:     standalone runtime (python-build-standalone)
  - Environment: venv (--copies + relocatable, fully portable)
  - ComfyUI:    v0.27.0 (git clone, updatable via update scripts)
  - PyTorch:    2.12.0+cu130
  - torchvision: 0.27.0+cu130
  - torchaudio: 2.11.0+cu130

================================================================================
  Project: https://github.com/NyaaCaster/ComfyUI_linux_portable_nvidia
================================================================================
