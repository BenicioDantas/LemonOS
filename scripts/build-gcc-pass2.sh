#!/usr/bin/env bash
# PitayaOS LFS - Build GCC Pass 2 (Final)
# Capítulo 6.2 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building GCC (Pass 2) - Chapter 6.2"

# Create build directory
mkdir -p "${BUILD_DIR}/gcc-pass2"
cd "${BUILD_DIR}/gcc-pass2"

# Configure GCC pass 2 (final)
../${LFS_SOURCES}/gcc-${GCC_VER}/configure \
    --prefix=${TOOLS} \
    --target=${TARGET_TRIPLE} \
    --with-sysroot=${LFS} \
    --with-newlib \
    --with-slibdir=${TOOLS}/lib \
    --enable-languages=c,c++ \
    --enable-shared \
    --enable-languages=all \
    --enable-threads=posix \
    --enable-languages=c \
    --disable-multilib \
    --enable-bootstrap \
    --enable-c99

# Build with maximum parallelism
make -j${NPROC} all

# Install
make -j${NPROC} install

echo "[SUCCESS] GCC Pass 2 (Final) complete"