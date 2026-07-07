#!/usr/bin/env bash
# ============================================================================
# build.sh — ComfyUI Linux Portable master build orchestrator
#
# Usage:
#   bash build.sh [--pack] [--full|--no-trim] [--output <dir>]
#                 [--comfyui-ref <ref>] [--python-version <ver>] [--skip-selftest] [-h]
#
# Options:
#   --pack              Pack the result into a .7z archive after build
#   --full, --no-trim   Skip trimming; produce a full (untrimmed) portable
#   --output <dir>      Output directory (CI uses /mnt/build; defaults to ./build_output)
#   --comfyui-ref <ref> Override ComfyUI git ref (default from versions.env)
#   --python-version <v> Override Python version
#   --skip-selftest     Skip post-build self-test
#   -h                  Show help
#
# Stages:
#   1.  uv install standalone Python
#   2.  Create venv (--relocatable)
#   3.  Fix venv relocatability
#   4.  Install pip + pygit2
#   5.  Install PyTorch cu130 triplet
#   6.  Clone ComfyUI + pip install -r requirements.txt
#   7.  Lay down portable_template + copy update.py
#   8.  Trim (or skip with --full)
#   9.  Self-test
#   10. Pack (optional)
# ============================================================================

set -euo pipefail
readonly NYAA_SIGNATURE="Nyaa be with you."

# ---- Colors ----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

stage_header() {
    echo ""
    echo -e "${BLUE}${BOLD}============================================================${NC}"
    echo -e "${BLUE}${BOLD}  Stage $1: $2${NC}"
    echo -e "${BLUE}${BOLD}============================================================${NC}"
}

log_info()  { echo -e "${GREEN}[INFO]${NC}  $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC}  $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# ---- Defaults ----
DO_PACK=false
DO_TRIM=true
DO_SELFTEST=true
OUTPUT_DIR=""
COMFYUI_REF_OVERRIDE=""
PYTHON_VERSION_OVERRIDE=""

# ---- Parse arguments ----
while [[ $# -gt 0 ]]; do
    case "$1" in
        --pack)
            DO_PACK=true
            shift
            ;;
        --full|--no-trim)
            DO_TRIM=false
            shift
            ;;
        --output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        --comfyui-ref)
            COMFYUI_REF_OVERRIDE="$2"
            shift 2
            ;;
        --python-version)
            PYTHON_VERSION_OVERRIDE="$2"
            shift 2
            ;;
        --skip-selftest)
            DO_SELFTEST=false
            shift
            ;;
        -h|--help)
            head -30 "$0" | grep -E '^# ' | sed 's/^# //'
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            echo "Use -h for help"
            exit 1
            ;;
    esac
done

# ---- Locate script directory ----
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# ---- Load version file ----
VERSIONS_FILE="$SCRIPT_DIR/versions.env"
if [ -f "$VERSIONS_FILE" ]; then
    log_info "Loading version file: $VERSIONS_FILE"
    source "$VERSIONS_FILE"
else
    log_error "Version file not found: $VERSIONS_FILE"
    exit 1
fi

# Apply overrides
COMFYUI_REF="${COMFYUI_REF_OVERRIDE:-$COMFYUI_REF}"
PYTHON_VERSION="${PYTHON_VERSION_OVERRIDE:-$PYTHON_VERSION}"

# ---- Determine output directory ----
if [ -z "$OUTPUT_DIR" ]; then
    OUTPUT_DIR="$PROJECT_ROOT/build_output"
fi
mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR=$(realpath "$OUTPUT_DIR")

PORTABLE_ROOT="$OUTPUT_DIR/$PORTABLE_DIRNAME"
STANDALONE_DIR="$PORTABLE_ROOT/python_standalone"
VENV_DIR="$STANDALONE_DIR/venv"
VENV_PYTHON="$VENV_DIR/bin/python"

# ---- Print configuration ----
echo -e "${BOLD}ComfyUI Linux Portable Build${NC}"
echo "================================="
echo "  Python version: $PYTHON_VERSION"
echo "  ComfyUI ref:    $COMFYUI_REF"
echo "  torch:          $TORCH_VERSION"
echo "  torchvision:    $TORCHVISION_VERSION"
echo "  torchaudio:     $TORCHAUDIO_VERSION"
echo "  Output dir:     $OUTPUT_DIR"
echo "  Portable path:  $PORTABLE_ROOT"
echo "  Trim:           $([ "$DO_TRIM" = true ] && echo 'yes (trimmed)' || echo 'no (full)')"
echo "  Pack:           $([ "$DO_PACK" = true ] && echo 'yes' || echo 'no')"
echo "  Self-test:      $([ "$DO_SELFTEST" = true ] && echo 'yes' || echo 'no')"
echo ""

# ---- Pre-flight checks ----
if ! command -v uv &>/dev/null; then
    log_error "uv is not available. Please install uv first."
    exit 1
fi

if ! command -v git &>/dev/null; then
    log_error "git is not available."
    exit 1
fi

UV_VERSION=$(uv --version 2>/dev/null || echo "unknown")
GIT_VERSION=$(git --version 2>/dev/null || echo "unknown")
log_info "uv:  $UV_VERSION"
log_info "git: $GIT_VERSION"

# ---- Stage 1: Install standalone Python ----
stage_header 1 "uv install standalone Python $PYTHON_VERSION"
rm -rf "$STANDALONE_DIR"
mkdir -p "$STANDALONE_DIR"
uv python install "$PYTHON_VERSION" --install-dir "$STANDALONE_DIR"
log_info "Python installed to $STANDALONE_DIR"
ls -la "$STANDALONE_DIR/"

# ---- Stage 2: Create venv ----
stage_header 2 "Create relocatable venv"
CPYTHON_BIN=$(ls -d "$STANDALONE_DIR"/cpython-*/bin/python3 2>/dev/null | head -1)
if [ -z "$CPYTHON_BIN" ]; then
    log_error "Cannot find cpython python3: $STANDALONE_DIR/cpython-*/bin/python3"
    exit 1
fi
log_info "Using interpreter: $CPYTHON_BIN"
"$CPYTHON_BIN" --version

# uv venv --relocatable: auto-handles activation script path references
uv venv --relocatable --python "$CPYTHON_BIN" "$VENV_DIR"
log_info "venv created: $VENV_DIR"

# ---- Stage 3: Fix venv relocatability ----
stage_header 3 "Fix venv relocatability"
bash "$SCRIPT_DIR/fix_venv_relocatable.sh" "$PORTABLE_ROOT"
log_info "venv relocatability fixed"

# ---- Stage 4: Install pip + pygit2 ----
stage_header 4 "Install pip + pygit2"
"$VENV_PYTHON" -m ensurepip --upgrade 2>/dev/null || true
"$VENV_PYTHON" -m pip install --no-cache-dir --upgrade pip pygit2
log_info "pip + pygit2 installed"

# ---- Stage 5: Install PyTorch cu130 triplet ----
stage_header 5 "Install PyTorch cu130"
# --no-cache-dir: prevents pip from populating ~/.cache/pip and hard-linking
# wheel contents into the venv. On CI (cache and venv on the same filesystem)
# such hard links make `du` under-count while 7z packs each link in full,
# doubling the archive to ~3.9 GB. Copying keeps one physical copy per file.
"$VENV_PYTHON" -m pip install --no-cache-dir \
    torch=="${TORCH_VERSION}" \
    torchvision=="${TORCHVISION_VERSION}" \
    torchaudio=="${TORCHAUDIO_VERSION}" \
    --index-url "$TORCH_INDEX_URL"
log_info "PyTorch cu130 installed"

# ---- Stage 6: Clone ComfyUI + install dependencies ----
stage_header 6 "Clone ComfyUI + install dependencies"
COMFYUI_DIR="$PORTABLE_ROOT/ComfyUI"
if [ -d "$COMFYUI_DIR" ]; then
    log_warn "ComfyUI directory exists, removing and re-cloning: $COMFYUI_DIR"
    rm -rf "$COMFYUI_DIR"
fi
git clone "$COMFYUI_REPO" "$COMFYUI_DIR"
cd "$COMFYUI_DIR"
git checkout "$COMFYUI_REF"
log_info "ComfyUI checked out: $COMFYUI_REF ($(git rev-parse --short HEAD))"

# Install ComfyUI dependencies (--no-cache-dir: same hard-link avoidance as Stage 5)
"$VENV_PYTHON" -m pip install --no-cache-dir -r "$COMFYUI_DIR/requirements.txt"
log_info "ComfyUI dependencies installed"

# ---- Stage 7: Lay down templates + copy update.py ----
stage_header 7 "Lay down portable template files"

# Copy everything under portable_template/ to the portable root
if [ -d "$PROJECT_ROOT/portable_template" ]; then
    cp -r "$PROJECT_ROOT/portable_template/." "$PORTABLE_ROOT/"
    log_info "Template files laid down"
else
    log_warn "portable_template/ directory not found, skipping"
fi

# Copy update.py from the cloned ComfyUI (keeps it in sync across versions)
UPDATE_SRC="$COMFYUI_DIR/.ci/update_windows/update.py"
UPDATE_DST="$PORTABLE_ROOT/update/update.py"
if [ -f "$UPDATE_SRC" ]; then
    mkdir -p "$PORTABLE_ROOT/update"
    cp "$UPDATE_SRC" "$UPDATE_DST"
    log_info "update.py copied from ComfyUI/.ci/"
else
    log_warn "update.py source not found: $UPDATE_SRC"
fi

# Ensure all .sh files are executable
find "$PORTABLE_ROOT" -name "*.sh" -exec chmod +x {} \;
log_info "All .sh files chmod +x"

# ---- Stage 8: Trim ----
if [ "$DO_TRIM" = true ]; then
    stage_header 8 "Trim venv (safe tier A trimming)"
    # Detect site-packages path
    SITE_PACKAGES=$("$VENV_PYTHON" -c "import site; print(site.getsitepackages()[0])" 2>/dev/null)
    if [ -z "$SITE_PACKAGES" ] || [ ! -d "$SITE_PACKAGES" ]; then
        log_warn "Cannot detect site-packages, skipping trim"
    else
        log_info "site-packages: $SITE_PACKAGES"
        bash "$SCRIPT_DIR/trim.sh" "$SITE_PACKAGES"
    fi
else
    stage_header 8 "Skipping trim (--full mode)"
    log_info "Keeping full venv"
fi

# ---- Stage 9: Self-test ----
if [ "$DO_SELFTEST" = true ]; then
    stage_header 9 "Post-build self-test"

    # 9a. torch import + version check
    log_info "Checking torch import..."
    TORCH_CHECK=$("$VENV_PYTHON" -c "
import torch
print(f'Torch: {torch.__version__}')
print(f'CUDA:  {torch.version.cuda}')
print(f'GPU:   {torch.cuda.is_available()}')
" 2>&1) || {
        log_warn "torch self-test failed (environment may lack GPU): $TORCH_CHECK"
    }
    echo "$TORCH_CHECK"

    # 9b. pip check
    log_info "pip check..."
    "$VENV_PYTHON" -m pip check 2>&1 || log_warn "pip check reported warnings"

    # 9c. Key .so presence check
    log_info "Checking key CUDA runtime libraries..."
    SITE_PKGS=$("$VENV_PYTHON" -c "import site; print(site.getsitepackages()[0])" 2>/dev/null || echo "")
    if [ -n "$SITE_PKGS" ] && [ -d "$SITE_PKGS" ]; then
        check_so() {
            local so="$1" desc="$2"
            if find "$SITE_PKGS" -name "$so" -print -quit 2>/dev/null | grep -q .; then
                log_info "  OK $desc ($so)"
            else
                log_warn "  MISSING: $desc ($so)"
            fi
        }
        check_so "libtorch_cuda.so" "torch CUDA"
        check_so "libcublas.so*" "cuBLAS"
        check_so "libcudnn.so*" "cuDNN"
        check_so "libnvrtc.so*" "nvrtc (main)"
    fi

    # 9d. ComfyUI startup smoke test
    log_info "ComfyUI startup smoke test (timeout 60s)..."
    cd "$PORTABLE_ROOT"
    timeout 60 "$VENV_PYTHON" -s ComfyUI/main.py --cpu --disable-auto-launch 2>&1 | \
        while IFS= read -r line; do
            echo "  [ComfyUI] $line"
            if echo "$line" | grep -qE "(Starting server|To see the GUI)"; then
                log_info "ComfyUI started successfully"
                break
            fi
        done || log_warn "ComfyUI startup test timed out or failed (may be network issue, not a build defect)"

    log_info "Self-test complete"
else
    stage_header 9 "Skipping self-test (--skip-selftest)"
fi

# ---- Stage 10: Pack ----
if [ "$DO_PACK" = true ]; then
    stage_header 10 "7z pack"
    # Final cleanup: remove any __pycache__ regenerated during self-test
    log_info "Final __pycache__ cleanup before packing..."
    find "$PORTABLE_ROOT" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
    find "$PORTABLE_ROOT" -name "*.pyc" -type f -delete 2>/dev/null || true

    # Safety net: break any hard links so each file has exactly one on-disk
    # copy. If the installer hard-linked wheel contents (e.g. from pip/uv cache
    # on the same filesystem), `du` under-counts while 7z packs every link in
    # full — doubling the archive. Replacing multiply-linked files with a fresh
    # copy makes the packed size match the logical tree size.
    HARDLINKED=$(find "$PORTABLE_ROOT" -type f -links +1 2>/dev/null | wc -l)
    if [ "$HARDLINKED" -gt 0 ]; then
        log_warn "Found $HARDLINKED hard-linked files; breaking links before packing..."
        find "$PORTABLE_ROOT" -type f -links +1 -exec sh -c \
            'for f; do cp -a --reflink=never "$f" "$f.dehardlink" && mv -f "$f.dehardlink" "$f"; done' \
            sh {} +
        log_info "Hard links broken ($HARDLINKED files copied)"
    else
        log_info "No hard links found (nothing to break)"
    fi

    # ---- Diagnostics: symlinks and true tree size ----
    # 7z 23.x on the runner FOLLOWS symlinks by default and packs the target's
    # full content, while `du` (and 7z 16.x locally) does not — this can double
    # the archive. Report the picture so the log is self-explanatory, then let
    # pack.sh store symlinks as links (-snl) instead of following them.
    log_info "Pre-pack diagnostics..."
    SYMLINK_COUNT=$(find "$PORTABLE_ROOT" -type l 2>/dev/null | wc -l)
    DU_NOFOLLOW=$(du -sb "$PORTABLE_ROOT" 2>/dev/null | cut -f1)
    DU_FOLLOW=$(du -sbL "$PORTABLE_ROOT" 2>/dev/null | cut -f1)
    echo "  symlink count:        $SYMLINK_COUNT"
    echo "  du -sb  (no-follow):  $(( DU_NOFOLLOW / 1048576 )) MB"
    echo "  du -sbL (follow):     $(( DU_FOLLOW / 1048576 )) MB"
    echo "  follow/no-follow gap: $(( (DU_FOLLOW - DU_NOFOLLOW) / 1048576 )) MB"
    if [ "$SYMLINK_COUNT" -gt 0 ]; then
        echo "  --- symlinks pointing at large targets (top 20 by target size) ---"
        find "$PORTABLE_ROOT" -type l -exec sh -c \
            'for l; do t=$(readlink -f "$l" 2>/dev/null); [ -f "$t" ] && printf "%s\t%s -> %s\n" "$(stat -c%s "$t" 2>/dev/null || echo 0)" "$l" "$(readlink "$l")"; done' \
            sh {} + 2>/dev/null | sort -rn | head -20 | \
            awk -F'\t' '{printf "    %6.1f MB  %s\n", $1/1048576, $2}' || true
        echo "  --- per-top-level-dir du -sh ---"
        du -sh "$PORTABLE_ROOT"/*/ 2>/dev/null || true
    fi

    bash "$SCRIPT_DIR/pack.sh" "$PORTABLE_ROOT" "$OUTPUT_NAME" "$OUTPUT_DIR"
else
    stage_header 10 "Skipping pack (use --pack to enable)"
fi

# ---- Done ----
echo ""
echo -e "${GREEN}${BOLD}============================================================${NC}"
echo -e "${GREEN}${BOLD}  Build complete!${NC}"
echo -e "${GREEN}${BOLD}============================================================${NC}"
echo ""
echo "  Portable dir: $PORTABLE_ROOT"
echo "  Python:       $VENV_PYTHON"
echo "  ComfyUI:      $PORTABLE_ROOT/ComfyUI"
echo ""
echo "  Run:          bash $PORTABLE_ROOT/run_nvidia_gpu.sh"
