#!/usr/bin/env bash
# PitayaOS LFS - Build Glibc (Final)
# Capítulo 8.4 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building Glibc (Final) - Chapter 8.4"

# Create build directory
mkdir -p "${BUILD_DIR}/glibc-final"
cd "${BUILD_DIR}/glibc-final"

# Configure Glibc final
../${LFS_SOURCES}/glibc-${GLIBC_VER}/configure \
    --prefix=/usr \
    --enable-kernel=5.10 \
    --enable-add-ons \
    --enable-cet=yes \
    --with-headers=/usr/include \
    --disable-nls \
    --disable-profile \
    --enable-add-ons \
    --enable-bind-strong \
    --with-binutils-ver=${BINUTILS_VER} \
    --with-gcc-version=${GCC_VER}

# Build and install final
make -j${NPROC}
make install -j${NPROC}

echo "[SUCCESS] Glibc Final complete"