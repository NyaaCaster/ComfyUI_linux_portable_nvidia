#!/usr/bin/env bash
# ============================================================================
# trim.sh — Trim venv site-packages to reduce packaging footprint
#
# Usage: bash trim.sh <site_packages_path>
#   site_packages_path: full path to venv/lib/python3.13/site-packages/
#
# Tier A safe trimming (verified safe for single-GPU RTX inference):
#   __pycache__ / nvidia/nvshmem / libnvrtc*.alt.so* / libcusolverMg*
#   libnvperf_* / libcufftw* / libnvblas* / libcheckpoint* / libpcsamplingutil*
#   libcudnn_engines_precompiled / *.a / torch/include / tests/ / test/ / *.pyi
#   comfyui workflow template media packages / torch/distributed
#
# Protected (hard-coded, NOT deleted — all are in torch DT_NEEDED chain):
#   nvidia/nccl (libnccl.so.2) / nvidia/cusparselt (libcusparseLt.so.0)
#   nvidia/nvshmem (libnvshmem_host.so.3 via libtorch_nvshmem.so)
#   nvidia/cu13/lib/libcufile.so.0 / nvidia/cu13/lib/libcupti.so.13
#   nvidia/cusparse / cublas / cudnn / cufft / curand / nvrtc(main) / nvJitLink
# ============================================================================

set -euo pipefail
readonly NYAA_SIGNATURE="Nyaa be with you."

SITE_PACKAGES="${1:-}"

if [ -z "$SITE_PACKAGES" ]; then
    echo "Usage: $0 <site_packages_path>"
    echo "  e.g.: $0 /path/to/python_standalone/venv/lib/python3.13/site-packages/"
    exit 1
fi

if [ ! -d "$SITE_PACKAGES" ]; then
    echo "ERROR: site-packages directory not found: $SITE_PACKAGES"
    exit 1
fi

echo "=== trim: starting site-packages trimming ==="
echo "  Target: $SITE_PACKAGES"
echo ""

TOTAL_SAVED=0

# Helper: delete a single directory/file and report reclaimed space
trim_item() {
    local path="$1"
    local desc="$2"
    local target="${SITE_PACKAGES}/${path}"

    if [ -e "$target" ] || [ -d "$target" ]; then
        local size_bytes
        size_bytes=$(du -sb "$target" 2>/dev/null | cut -f1 || echo 0)
        local size_mb=$(( size_bytes / 1048576 ))
        rm -rf "$target"
        TOTAL_SAVED=$(( TOTAL_SAVED + size_bytes ))
        echo "  DELETED: $desc ($size_mb MB)"
    else
        echo "  SKIP (not found): $desc"
    fi
}

# Helper: batch delete by glob pattern (matches against find full paths)
trim_glob() {
    local pattern="$1"
    local desc="$2"
    local count=0
    local size_bytes=0

    while IFS= read -r -d '' f; do
        local s
        s=$(du -sb "$f" 2>/dev/null | cut -f1 || echo 0)
        size_bytes=$(( size_bytes + s ))
        rm -rf "$f"
        count=$(( count + 1 ))
    done < <(find "$SITE_PACKAGES" -path "$pattern" -print0 2>/dev/null || true)

    if [ "$count" -gt 0 ]; then
        local size_mb=$(( size_bytes / 1048576 ))
        TOTAL_SAVED=$(( TOTAL_SAVED + size_bytes ))
        echo "  DELETED: $count x $desc ($size_mb MB)"
    else
        echo "  SKIP (not found): $desc"
    fi
}

echo "--- Tier A trimming (safe for single-GPU inference) ---"

# __pycache__ directories (~250M)
trim_glob "*/__pycache__" "__pycache__ dirs"

# Multi-GPU / shared-memory libs
# NOTE: nvidia/cusparselt KEPT — libcusparseLt.so.0 is a torch DT_NEEDED
# NOTE: nvidia/nccl KEPT — libnccl.so.2 is a torch DT_NEEDED
# NOTE: nvidia/nvshmem KEPT — libnvshmem_host.so.3 is a transitive DT_NEEDED (via libtorch_nvshmem.so)
# Only nvidia-package-level items that are NOT DT_NEEDED can be deleted here.
# Most NVIDIA libs live under nvidia/cu13/lib/ and are checked individually below.

# Alternate NVRTC libraries (~105M + 4M)
# libnvrtc.so (main) is KEPT; only the .alt variant is removed
trim_glob "*/nvidia/*/lib/libnvrtc*.alt.so*" "libnvrtc*.alt.so (alternate JIT)"
trim_glob "*/nvidia/*/lib/libnvrtc-builtins.alt*" "libnvrtc-builtins.alt (alternate)"

# Multi-GPU solver (~100M)
trim_glob "*/nvidia/*/lib/libcusolverMg*" "libcusolverMg (multi-GPU solver)"

# Performance profiling libs (~31M + 5M)
trim_glob "*/nvidia/*/lib/libnvperf_host*" "libnvperf_host (profiling)"
trim_glob "*/nvidia/*/lib/libnvperf_target*" "libnvperf_target (profiling)"

# Precompiled cuDNN engines (~235M) — runtime-compiled version (libcudnn_engines_runtime_compiled.so) is kept
# First run will JIT-compile engines, then inference proceeds normally
trim_glob "*/nvidia/cudnn/lib/libcudnn_engines_precompiled*" "cuDNN precompiled engines"

# Non-essential NVIDIA utility libs (none are in the torch DT_NEEDED chain)
trim_glob "*/nvidia/*/lib/libcufftw*" "libcufftw (FFTW interface)"
trim_glob "*/nvidia/*/lib/libnvblas*" "libnvblas (BLAS wrapper)"
trim_glob "*/nvidia/*/lib/libcheckpoint*" "libcheckpoint"
# libcufile, libcupti are KEPT — both are libtorch_cuda.so DT_NEEDED
# libnvshmem_host is KEPT — transitive DT_NEEDED via libtorch_nvshmem.so
trim_glob "*/nvidia/*/lib/libpcsamplingutil*" "libpcsamplingutil"

# torch components not needed for inference
# NOTE: torch/distributed is imported by torch.utils.data.DataLoader at import time — DO NOT DELETE
trim_glob "*/torch/share/*" "torch/share (cmake files)"
trim_glob "*/torch/utils/benchmark/*" "torch benchmark utils"

# Static libraries (~75M)
trim_glob "*.a" ".a static libraries"

# Headers (~38M)
trim_item "torch/include" "torch/include (C++ headers)"

# In-package test directories (~36M)
trim_glob "*/tests" "in-package tests/ dirs"
trim_glob "*/test" "in-package test/ dirs"

# .pyi stub files (~4M)
trim_glob "*.pyi" ".pyi stub files"

# ComfyUI workflow template media packages (~370M)
# These are pre-loaded workflow template media files; removing them does not
# affect core ComfyUI functionality. Templates can be downloaded on demand.
trim_glob "*/comfyui_workflow_templates_media_video*" "workflow template media (video)"
trim_glob "*/comfyui_workflow_templates_media_api*" "workflow template media (api)"
trim_glob "*/comfyui_workflow_templates_media_other*" "workflow template media (other)"
trim_glob "*/comfyui_workflow_templates_media_image*" "workflow template media (image)"
trim_glob "*/comfyui_workflow_templates_media_assets*" "workflow template media (assets)"

# ComfyUI embedded docs (~49M)
# Contextual help documentation for nodes; removing saves ~49MB.
# Core ComfyUI functionality is unaffected.
trim_glob "*/comfyui_embedded_docs/docs/*" "comfyui embedded docs"

echo ""
TOTAL_MB=$(( TOTAL_SAVED / 1048576 ))
echo "=== trim: done, reclaimed approximately ${TOTAL_MB} MB ==="
