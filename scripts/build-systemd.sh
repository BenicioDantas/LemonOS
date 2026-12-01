#!/usr/bin/env bash
# PitayaOS LFS - Build Systemd
# Capítulo 8.21 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building Systemd - Capítulo 8.21"

# Create build directory
mkdir -p "${BUILD_DIR}/systemd"
cd "${BUILD_DIR}/systemd"

# Configure systemd
../${LFS_SOURCES}/systemd-${SYSTEMD_VER}/configure \
    --prefix=/tools \
    --host=${TARGET_TRIPLE} \
    --build=$(./build-id) \
    --enable-kernel=5.10 \
    --enable-gtk-doc \
    --enable-pie \
    --enable-ld+w \
    --enable-plugins \
    --enable-pcre2 \
    --enable-systemd-boot \
    --enable-pcre2

# Build with maximum parallelism
make -j${NPROC}

# Install
make install

# Create necessary symlinks
ln -sfn /tools/lib/libc.so.6 /lib/libc.so.6
ln -sfn /tools/lib/libpthread.so.0 /lib/libpthread.so.0
ln -sfn /tools/lib/libcrypt.so.1 /lib/libcrypt.so.1

echo "[SUCCESS] Systemd complete"