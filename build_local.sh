#!/usr/bin/env bash
set -euo pipefail

# Local PC build script for POCO C71 (serenity) stock GKI kernel 5.15.194
# Works on Ubuntu / Debian (native Linux or WSL2).
#
# Usage examples:
#   ./build_local.sh                       # default: ThinLTO, android13-5.15.194_r00
#   LTO_MODE=none ./build_local.sh         # for PCs with <= 8 GB RAM
#   LTO_MODE=full ./build_local.sh         # exact stock Full LTO (needs 24+ GB RAM)
#   JOBS=2 LTO_MODE=none ./build_local.sh  # limit CPU threads

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL_REF="${KERNEL_REF:-android13-5.15.194_r00}"
LTO_MODE="${LTO_MODE:-thin}"
LOCALVERSION="${LOCALVERSION:--android13-8}"
JOBS="${JOBS:-$(nproc)}"

CLANG_DIR="${ROOT_DIR}/clang"
KERNEL_DIR="${ROOT_DIR}/common"
OUT_DIR="${ROOT_DIR}/out"
DIST_DIR="${ROOT_DIR}/dist"

if [ "${1:-}" = "--install-deps" ]; then
  echo "==> Installing Ubuntu/Debian build dependencies..."
  sudo apt-get update
  sudo apt-get install -y --no-install-recommends \
    bc bison build-essential cpio curl device-tree-compiler dwarves \
    flex git libelf-dev libssl-dev lz4 python3 rsync tar xz-utils zstd
fi

# Check essential host tools
for tool in bc bison flex git curl tar make python3; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "ERROR: '${tool}' is not installed."
    echo "Run: ./build_local.sh --install-deps"
    exit 1
  fi
done

# 1. Download AOSP Clang 14.0.7 (r450784e) if missing
if [ ! -x "${CLANG_DIR}/bin/clang" ]; then
  echo "==> Downloading AOSP Clang 14.0.7 (r450784e)..."
  mkdir -p "${CLANG_DIR}"
  TMP_TAR="$(mktemp /tmp/clang-r450784e.XXXXXX.tar.gz)"
  curl -fL \
    "https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/master-kernel-build-2022/clang-r450784e.tar.gz" \
    -o "${TMP_TAR}"
  tar -xzf "${TMP_TAR}" -C "${CLANG_DIR}"
  rm -f "${TMP_TAR}"
else
  echo "==> Reusing existing Clang in ${CLANG_DIR}"
fi
"${CLANG_DIR}/bin/clang" --version | head -n 1

# 2. Clone AOSP android13-5.15 kernel source if missing
if [ ! -d "${KERNEL_DIR}/.git" ]; then
  echo "==> Cloning AOSP kernel/common (${KERNEL_REF})..."
  git clone --depth=1 --branch "${KERNEL_REF}" \
    https://android.googlesource.com/kernel/common \
    "${KERNEL_DIR}"
else
  echo "==> Reusing existing kernel source in ${KERNEL_DIR}"
fi

# 3. Compile kernel
echo "==> Starting build (LTO_MODE=${LTO_MODE}, JOBS=${JOBS}, LOCALVERSION=${LOCALVERSION})..."
KERNEL_DIR="${KERNEL_DIR}" \
CLANG_DIR="${CLANG_DIR}" \
OUT_DIR="${OUT_DIR}" \
LTO_MODE="${LTO_MODE}" \
LOCALVERSION="${LOCALVERSION}" \
JOBS="${JOBS}" \
  "${ROOT_DIR}/build.sh"

# 4. Copy outputs to dist/
mkdir -p "${DIST_DIR}"
cp "${OUT_DIR}/arch/arm64/boot/Image" "${DIST_DIR}/Image"
cp "${OUT_DIR}/.config" "${DIST_DIR}/kernel.config"
[ -f "${OUT_DIR}/vmlinux.symvers" ] && cp "${OUT_DIR}/vmlinux.symvers" "${DIST_DIR}/vmlinux.symvers" || true
[ -f "${OUT_DIR}/System.map" ] && cp "${OUT_DIR}/System.map" "${DIST_DIR}/System.map" || true
(cd "${DIST_DIR}" && sha256sum Image > Image.sha256)

echo ""
echo "==> Done! Output files in ${DIST_DIR}:"
ls -lh "${DIST_DIR}/Image"
strings "${DIST_DIR}/Image" | grep -m1 "Linux version 5\." || true
cat "${DIST_DIR}/Image.sha256"
