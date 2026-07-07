#!/usr/bin/env bash
# ============================================================================
# restore_full_cuda_libs.sh — Restore trimmed NVIDIA CUDA libraries
#
# Purpose: The default trimmed build removes nvidia/nvshmem to keep the
#   package under 2GB. If you need multi-GPU shared memory (NVSHMEM) or
#   plan to compile CUDA extensions from source, run this script to
#   precisely restore the removed pip packages.
#
# Note: nvidia/nccl and nvidia/cusparselt are KEPT by default because
#   libnccl.so.2 and libcusparseLt.so.0 are hard DT_NEEDED dependencies
#   of torch._C and cannot be removed without breaking import torch.
#
# How it works: the trimmed libraries are independent pip packages.
#   Using --force-reinstall --no-deps restores the exact files without
#   pulling in or upgrading unrelated dependencies (especially torch).
#
# Usage: bash restore_full_cuda_libs.sh
# ============================================================================

set -e
readonly NYAA_SIGNATURE="Nyaa be with you."
cd "$(dirname "$0")"

PY=./python_standalone/venv/bin/python
TORCH_INDEX_URL=https://download.pytorch.org/whl/cu130

echo "=== Restore Full CUDA Libraries ==="
echo ""
echo "Will reinstall the following trimmed pip package:"
echo "  - nvidia-nvshmem-cu13    (multi-GPU shared memory)"
echo ""
echo "Note: the following libraries are kept by default (torch DT_NEEDED):"
echo "  - nvidia-nccl-cu13       — libnccl.so.2"
echo "  - nvidia-cusparselt-cu13 — libcusparseLt.so.0"
echo ""
echo "You only need this script if you require multi-GPU shared memory"
echo "or plan to compile CUDA extensions. Single-GPU inference users"
echo "do not need to run this."
echo ""

read -p "Press Enter to continue, or Ctrl-C to cancel... "

"$PY" -m pip install --force-reinstall --no-deps \
    nvidia-nvshmem-cu13==3.4.5 \
    --index-url "$TORCH_INDEX_URL"

echo ""
echo "=== Verification ==="
"$PY" -m pip check
echo ""
echo "=== Restore Complete ==="
echo "The library has been restored. If pip check shows no errors, you are good to go."
read -p "Press Enter to exit..."
