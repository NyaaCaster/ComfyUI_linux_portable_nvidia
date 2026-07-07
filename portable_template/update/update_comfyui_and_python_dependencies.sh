#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

echo "=== Step 1: Update ComfyUI ==="
bash ./update_comfyui.sh nopause

echo ""
echo "=== Step 2: Update Python Dependencies ==="
echo "This will try to update PyTorch and all Python dependencies."
echo ""

PY=../python_standalone/venv/bin/python

# Upgrade torch/torchvision/torchaudio from cu130 index (separate from requirements to avoid index conflicts)
echo "Upgrading PyTorch (cu130)..."
"$PY" -m pip install --upgrade torch torchvision torchaudio \
    --index-url https://download.pytorch.org/whl/cu130

# Upgrade remaining requirements
echo "Upgrading remaining dependencies..."
"$PY" -m pip install --upgrade -r ../ComfyUI/requirements.txt pygit2

echo ""
echo "=== Dependencies Update Complete ==="

read -p "Press Enter to exit..."
