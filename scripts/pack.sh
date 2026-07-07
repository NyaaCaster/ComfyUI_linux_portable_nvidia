#!/usr/bin/env bash
# ============================================================================
# pack.sh — 7z-pack the portable tree with hard <2GB size gate
#
# Usage: bash pack.sh <portable_dir> <output_name> [output_dir]
#   portable_dir: path to the portable directory
#   output_name:  output filename without extension, e.g. ComfyUI_linux_portable_nvidia
#   output_dir:   output directory (optional, defaults to current directory)
#
# 7z parameters (official extreme compression, verified locally):
#   -t7z -m0=lzma2 -mx=9 -mfb=273 -md=1024m -ms=on -mf=BCJ2
#
# Hard gate: the resulting archive MUST be <2GB (2147483648 bytes).
#   Exceeding this limit fails the build (exit 1) to prevent invalid releases.
# ============================================================================

set -euo pipefail
readonly NYAA_SIGNATURE="Nyaa be with you."

PORTABLE_DIR="${1:-}"
OUTPUT_NAME="${2:-}"
OUTPUT_DIR="${3:-.}"

if [ -z "$PORTABLE_DIR" ] || [ -z "$OUTPUT_NAME" ]; then
    echo "Usage: $0 <portable_dir> <output_name> [output_dir]"
    echo "  portable_dir: path to the portable directory"
    echo "  output_name:  output filename without extension"
    echo "  output_dir:   output directory (optional, defaults to current dir)"
    exit 1
fi

if [ ! -d "$PORTABLE_DIR" ]; then
    echo "ERROR: portable directory not found: $PORTABLE_DIR"
    exit 1
fi

# Check 7z availability
if ! command -v 7z &>/dev/null; then
    echo "ERROR: 7z is not available. Please install p7zip-full."
    exit 1
fi

# Resolve to absolute paths
PORTABLE_DIR=$(realpath "$PORTABLE_DIR")
OUTPUT_DIR=$(realpath "$OUTPUT_DIR")
mkdir -p "$OUTPUT_DIR"

ARCHIVE_PATH="${OUTPUT_DIR}/${OUTPUT_NAME}.7z"
PORTABLE_PARENT=$(dirname "$PORTABLE_DIR")
PORTABLE_BASENAME=$(basename "$PORTABLE_DIR")

# GitHub release asset hard limit: 2GB (2147483648 bytes)
MAX_SIZE=$(( 2 * 1024 * 1024 * 1024 ))

echo "=== pack: 7z packaging ==="
echo "  Source dir:  $PORTABLE_DIR"
echo "  Output:      $ARCHIVE_PATH"
echo "  Parameters:  -mx=9 -md=768m -ms=on -mf=BCJ2"
echo "  Size limit:  2GB (2147483648 bytes)"

# Report source directory size
SRC_SIZE=$(du -sb "$PORTABLE_DIR" | cut -f1)
SRC_SIZE_GB=$(echo "scale=2; $SRC_SIZE / 1073741824" | bc 2>/dev/null || echo "?")
echo "  Source size: ${SRC_SIZE_GB} GB"

# ---- Pack ----
echo ""
echo "  Compressing (estimated 5–15 minutes)..."
START_TIME=$(date +%s)

cd "$PORTABLE_PARENT"
# -snl: store symbolic links as links instead of following them. 7z >= 21
# follows symlinks by default and would pack each target's full content,
# doubling the archive when the venv contains .so version symlinks
# (libX.so -> libX.so.N) and interpreter lib links. -snl keeps one physical
# copy plus a tiny link entry, and 7z recreates the links on extraction.
7z a -t7z -m0=lzma2 -mx=9 -mfb=128 -md=768m -ms=on -mf=BCJ2 -snl \
    "$ARCHIVE_PATH" "$PORTABLE_BASENAME"

END_TIME=$(date +%s)
ELAPSED=$(( END_TIME - START_TIME ))
ELAPSED_MIN=$(( ELAPSED / 60 ))
ELAPSED_SEC=$(( ELAPSED % 60 ))
echo "  Compression finished in: ${ELAPSED_MIN}m${ELAPSED_SEC}s"

# ---- Size gate ----
ARCHIVE_SIZE=$(stat --format=%s "$ARCHIVE_PATH" 2>/dev/null || stat -f%z "$ARCHIVE_PATH" 2>/dev/null)
ARCHIVE_SIZE_MB=$(( ARCHIVE_SIZE / 1048576 ))
ARCHIVE_SIZE_GB=$(echo "scale=2; $ARCHIVE_SIZE / 1073741824" | bc 2>/dev/null || echo "?")

echo ""
echo "  .7z size:  ${ARCHIVE_SIZE_MB} MB (${ARCHIVE_SIZE_GB} GB)"

if [ "$ARCHIVE_SIZE" -ge "$MAX_SIZE" ]; then
    OVER_MB=$(( (ARCHIVE_SIZE - MAX_SIZE) / 1048576 ))
    echo ""
    echo "ERROR: .7z archive exceeds 2GB limit! Over by approximately ${OVER_MB} MB"
    echo "   Current size: ${ARCHIVE_SIZE} bytes"
    echo "   Limit:        ${MAX_SIZE} bytes"
    rm -f "$ARCHIVE_PATH"
    exit 1
fi

UNDER_MB=$(( (MAX_SIZE - ARCHIVE_SIZE) / 1048576 ))
echo "  PASS: ${UNDER_MB} MB remaining under 2GB limit"

echo "=== pack: done ==="
echo "  Artifact: $ARCHIVE_PATH"
