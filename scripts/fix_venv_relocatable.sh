#!/usr/bin/env bash
# ============================================================================
# fix_venv_relocatable.sh — Fix venv relocatability (the portability linchpin)
#
# Usage: bash fix_venv_relocatable.sh <portable_root>
#   portable_root: root of the portable tree (contains python_standalone/)
#
# What it does:
#   1. Detect cpython directory name dynamically (no hardcoded patch number)
#   2. Rewrite venv/bin/python* symlinks to relative paths
#   3. Rewrite pyvenv.cfg home to relative, remove executable=/command= lines
#   4. Verify sys.prefix points to the correct location
#
# Background: uv venv --relocatable still produces absolute-path symlinks
#   in venv/bin/python, which break when the directory is moved or renamed.
#   This script fixes that.
# ============================================================================

set -euo pipefail
readonly NYAA_SIGNATURE="Nyaa be with you."

PORTABLE_ROOT="${1:-}"

if [ -z "$PORTABLE_ROOT" ]; then
    echo "Usage: $0 <portable_root>"
    echo "  portable_root: root of the portable tree (contains python_standalone/)"
    exit 1
fi

STANDALONE_DIR="$PORTABLE_ROOT/python_standalone"
VENV_DIR="$STANDALONE_DIR/venv"

if [ ! -d "$STANDALONE_DIR" ]; then
    echo "ERROR: python_standalone directory not found: $STANDALONE_DIR"
    exit 1
fi

if [ ! -d "$VENV_DIR" ]; then
    echo "ERROR: venv directory not found: $VENV_DIR"
    exit 1
fi

echo "=== fix_venv_relocatable: fixing venv relocatability ==="

# ---- 1. Detect cpython directory name ----
CPY_DIRNAME=$(basename "$(ls -d "$STANDALONE_DIR"/cpython-3.13.*-linux-x86_64-gnu 2>/dev/null | head -1)")
if [ -z "$CPY_DIRNAME" ]; then
    echo "ERROR: cpython-* directory not found in $STANDALONE_DIR/"
    exit 1
fi
echo "  Detected cpython directory: $CPY_DIRNAME"

# ---- 2. Fix venv/bin/python* symlinks ----
# python  -> ../../cpython-*/bin/python3
# python3 -> python
# python3.13 -> python3
echo "  Fixing venv/bin/ symlinks..."
VENV_BIN="$VENV_DIR/bin"

# Main python symlink points to cpython's python3
if [ -L "$VENV_BIN/python" ]; then
    ln -sf "../../${CPY_DIRNAME}/bin/python3" "$VENV_BIN/python"
    echo "    python -> ../../${CPY_DIRNAME}/bin/python3"
fi

# python3 -> python (chain of relative symlinks)
if [ -L "$VENV_BIN/python3" ] || [ -f "$VENV_BIN/python3" ]; then
    ln -sf "python" "$VENV_BIN/python3"
    echo "    python3 -> python"
fi

# python3.13 -> python3 (chain of relative symlinks)
PY_VER_SHORT="${PYTHON_VERSION:-3.13}"
MAJOR_MINOR="${PY_VER_SHORT}"
if [ -L "$VENV_BIN/python${MAJOR_MINOR}" ] || [ -f "$VENV_BIN/python${MAJOR_MINOR}" ]; then
    ln -sf "python3" "$VENV_BIN/python${MAJOR_MINOR}"
    echo "    python${MAJOR_MINOR} -> python3"
fi

# ---- 3. Fix pyvenv.cfg ----
PYVENV_CFG="$VENV_DIR/pyvenv.cfg"
if [ -f "$PYVENV_CFG" ]; then
    echo "  Fixing pyvenv.cfg..."
    # Rewrite home to relative path, remove executable=/command= lines
    sed -e "s|^home = .*|home = ../${CPY_DIRNAME}/bin|" \
        -e '/^executable = /d' \
        -e '/^command = /d' \
        "$PYVENV_CFG" > "${PYVENV_CFG}.tmp"
    mv "${PYVENV_CFG}.tmp" "$PYVENV_CFG"
    echo "    home -> ../${CPY_DIRNAME}/bin (relative)"
    echo "    Removed executable=/command= lines"
else
    echo "WARNING: pyvenv.cfg not found in $VENV_DIR"
fi

# ---- 4. Verify ----
echo "  Verifying sys.prefix..."
VENV_PYTHON="$VENV_BIN/python"
if [ -x "$VENV_PYTHON" ] || [ -L "$VENV_PYTHON" ]; then
    ACTUAL_PREFIX=$("$VENV_PYTHON" -c "import sys; print(sys.prefix)" 2>&1) || {
        echo "WARNING: Cannot run venv python to verify sys.prefix: $ACTUAL_PREFIX"
    }
    # sys.prefix should point to the venv directory itself
    if [ "$ACTUAL_PREFIX" = "$VENV_DIR" ]; then
        echo "    OK sys.prefix correct: $ACTUAL_PREFIX"
    else
        echo "    NOTE: sys.prefix = $ACTUAL_PREFIX (expected $VENV_DIR)"
        echo "    This is expected if the directory has already been moved."
    fi
else
    echo "WARNING: venv/bin/python is not executable, skipping verification"
fi

echo "=== fix_venv_relocatable: done ==="
