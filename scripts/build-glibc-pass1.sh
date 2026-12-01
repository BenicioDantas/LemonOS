#!/usr/bin/env bash
# PitayaOS LFS - Build Glibc (Pass 1)
# Capítulo 5.5 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building Glibc (Pass 1) - Chapter 5.5"

# Create build directory
mkdir -p "${BUILD_DIR}/glibc-pass1"
cd "${BUILD_DIR}/glibc-pass1"

# Configure Glibc
../${LFS_SOURCES}/glibc-${GLIBC_VER}/configure \
    --prefix=${TOOLS} \
    --enable-kernel=5.10 \
    --enable-add-ons \
    --enable-cet=yes \
    --with-headers=${TOOLS}/include \
    --disable-nls \
    --disable-profile \
    --enable-add-ons \
    --enable-bind-strong \
    --with-binutils-ver=${BINUTILS_VER} \
    --with-gcc-version=${GCC_VER}

# Build with maximum parallelism
make -j${NPROC}

# Install
make install -j${NPROC}

# Update CA certificates if needed
if [ -f /usr/sbin/update-ca-certificates ]; then
    update-ca-certificates 2>/dev/null || true
fi

echo "[SUCCESS] Glibc Pass 1 complete"