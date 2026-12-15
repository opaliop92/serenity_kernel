#!/usr/bin/env bash
set -euo pipefail

KERNEL_DIR="${KERNEL_DIR:-$(pwd)/common}"
CLANG_DIR="${CLANG_DIR:-$(pwd)/clang}"
OUT_DIR="${OUT_DIR:-$(pwd)/out}"
LTO_MODE="${LTO_MODE:-full}"
LOCALVERSION="${LOCALVERSION:--android13-8}"
JOBS="${JOBS:-$(nproc)}"

export PATH="${CLANG_DIR}/bin:${PATH}"
export ARCH=arm64
export SUBARCH=arm64

MAKE_ARGS=(
  -C "${KERNEL_DIR}"
  O="${OUT_DIR}"
  ARCH=arm64
  LLVM=1
  LLVM_IAS=1
  CC=clang
  LD=ld.lld
  AR=llvm-ar
  NM=llvm-nm
  OBJCOPY=llvm-objcopy
  OBJDUMP=llvm-objdump
  READELF=llvm-readelf
  STRIP=llvm-strip
  HOSTCC=clang
  HOSTCXX=clang++
  HOSTLD=ld.lld
  KCFLAGS="-D__ANDROID_COMMON_KERNEL__"
  LOCALVERSION="${LOCALVERSION}"
)

mkdir -p "${OUT_DIR}"

echo "==> Generating gki_defconfig..."
make "${MAKE_ARGS[@]}" gki_defconfig

echo "==> Adjusting KMI and LTO config options..."
# Keep all exported KMI symbols so Unisoc/Xiaomi vendor_dlkm .ko modules load cleanly
"${KERNEL_DIR}/scripts/config" --file "${OUT_DIR}/.config" \
  --disable CONFIG_TRIM_UNUSED_KSYMS \
  --set-str CONFIG_UNUSED_KSYMS_WHITELIST "" \
  --disable CONFIG_LOCALVERSION_AUTO

if [ "${LTO_MODE}" = "none" ]; then
  "${KERNEL_DIR}/scripts/config" --file "${OUT_DIR}/.config" \
    --disable CONFIG_LTO_CLANG \
    --disable CONFIG_LTO_CLANG_FULL \
    --disable CONFIG_LTO_CLANG_THIN \
    --enable CONFIG_LTO_NONE
elif [ "${LTO_MODE}" = "thin" ]; then
  "${KERNEL_DIR}/scripts/config" --file "${OUT_DIR}/.config" \
    --enable CONFIG_LTO_CLANG \
    --disable CONFIG_LTO_CLANG_FULL \
    --enable CONFIG_LTO_CLANG_THIN
else
  "${KERNEL_DIR}/scripts/config" --file "${OUT_DIR}/.config" \
    --enable CONFIG_LTO_CLANG \
    --enable CONFIG_LTO_CLANG_FULL \
    --disable CONFIG_LTO_CLANG_THIN
fi

make "${MAKE_ARGS[@]}" olddefconfig

echo "==> Building ARM64 kernel Image with ${JOBS} jobs (LTO=${LTO_MODE})..."
make -j"${JOBS}" "${MAKE_ARGS[@]}" Image

echo "==> Build complete: ${OUT_DIR}/arch/arm64/boot/Image"
