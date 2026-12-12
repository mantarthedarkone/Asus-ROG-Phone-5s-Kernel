#!/bin/bash
# Build the IAmTheDarkOne MaxPower kernel (GPU overclock, experimental) for the ASUS ROG Phone 5s (anakin).
#   uname -r  ->  5.4.241-IAmTheDarkOne-MaxPower
#
# Requirements:
#   - Android clang 14.0.7 (r450784e), e.g. from
#     https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86
#   - aarch64-linux-gnu binutils (only for the --prefix/--gcc-toolchain probe)
#   - git submodule KernelSU checked out:  git submodule update --init
#
# Usage:
#   CLANG_DIR=/path/to/clang-r450784e ./build_maxpower.sh
#   JOBS=6 OUT=out_maxpower CLANG_DIR=... ./build_maxpower.sh
#
# Output: $OUT/arch/arm64/boot/Image (raw, uncompressed). Repack it into
# your device's boot.img (keep the existing ramdisk), e.g. with
# magiskboot or mkbootimg (boot header v3).
set -euo pipefail

cd "$(dirname "$0")"
: "${CLANG_DIR:?set CLANG_DIR to an Android clang 14.0.7 (r450784e) toolchain}"
OUT=${OUT:-out_maxpower}
JOBS=${JOBS:-$(nproc)}

[ -e KernelSU/kernel/Makefile ] || {
    echo "KernelSU submodule missing: run 'git submodule update --init'" >&2
    exit 1
}

export PATH="$CLANG_DIR/bin:$PATH"
export ARCH=arm64 SUBARCH=arm64
export KBUILD_BUILD_USER=${KBUILD_BUILD_USER:-IAmTheDarkOne}
export KBUILD_BUILD_HOST=${KBUILD_BUILD_HOST:-anakin}
# ASUS project switches the ROG 5/5s drivers key off.
export ASUS_BUILD_PROJECT=ZS673KS TARGET_BUILD_VARIANT=userdebug ONLY_GKI=0

ARGS=(O="$OUT" ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm
      OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip
      READELF=llvm-readelf HOSTCC=clang HOSTCXX=clang++
      CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_COMPAT=arm-none-eabi-
      CLANG_TRIPLE=aarch64-linux-gnu-
      KCFLAGS=-Wno-unneeded-internal-declaration
      # Empty LOCALVERSION stops scripts/setlocalversion appending '+'
      # for a git tree, so uname -r is exactly ...-IAmTheDarkOne-MaxPower.
      LOCALVERSION=)

make "${ARGS[@]}" anakin_maxpower_defconfig
make "${ARGS[@]}" -j"$JOBS" Image

echo
echo "Built: $OUT/arch/arm64/boot/Image"
cat "$OUT/include/config/kernel.release"
