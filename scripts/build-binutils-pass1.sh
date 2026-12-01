#!/usr/bin/env bash
# PitayaOS LFS - Build Binutils Pass 1
# Capítulo 5.2 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building Binutils (Pass 1) - Chapter 5.2"

# Create build directory
mkdir -p "${BUILD_DIR}/binutils-pass1"
cd "${BUILD_DIR}/binutils-pass1"

# Configure binutils
../${LFS_SOURCES}/binutils-${BINUTILS_VER}/configure \
    --prefix=${TOOLS} \
    --with-sysroot=${LFS} \
    --target=${TARGET_TRIPLE} \
    --disable-nls \
    --disable-werror \
    --enable-gprofng=no \
    --enable-new-dtags \
    --disable-default-plugins \
    --enable-default-hash-style=gnu \
    --with-gold-ldflags=' -Wl,-z,relro,-z,now' \
    --with-plugins \
    --with-zstd \
    --with-debuginfod

# Build with maximum parallelism
make -j${NPROC}

# Install
make install -j${NPROC}

echo "[SUCCESS] Binutils Pass 1 complete"