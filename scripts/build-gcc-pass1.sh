#!/usr/bin/env bash
# LemonOS LFS - Build GCC Pass 1
# Capítulo 5.4 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/lemonos/configs/versions.conf
source /home/paula/lemonos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/lemonos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/lemonos/build}

echo "[INFO] Building GCC (Pass 1) - Chapter 5.4"

# Create build directory
mkdir -p "${BUILD_DIR}/gcc-pass1"
cd "${BUILD_DIR}/gcc-pass1"

# Configure GCC pass 1
../${LFS_SOURCES}/gcc-${GCC_VER}/configure \
    --prefix=${TOOLS} \
    --target=${TARGET_TRIPLE} \
    --with-sysroot=${LFS} \
    --with-newlib \
    --without-headers \
    --enable-languages=c,c++ \
    --disable-nls \
    --disable-shared \
    --disable-multilib \
    --disable-decimal-float \
    --disable-threads \
    --disable-libatomic \
    --disable-libgomp \
    --disable-libquadmath \
    --disable-libssp \
    --disable-libvtv \
    --disable-libstdcxx \
    --enable-default-pie \
    --enable-default-ssp

# Build with maximum parallelism
make -j${NPROC} all-gcc all-target-libgcc

# Install
make -j${NPROC} install-gcc install-target-libgcc

echo "[SUCCESS] GCC Pass 1 complete"