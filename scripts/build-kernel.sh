#!/usr/bin/env bash
# LemonOS LFS - Build Linux Kernel
# Capítulo 8.3 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/lemonos/configs/versions.conf
source /home/paula/lemonos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/lemonos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/lemonos/build}

echo "[INFO] Building Linux Kernel - Chapter 8.3"

# Create build directory
mkdir -p "${BUILD_DIR}/linux"
cd "${BUILD_DIR}/linux"

# Copy LemonOS kernel config
cp /home/paula/lemonos/configs/kernel-config-x86_64 .config

# Make olddefconfig to sync with current kernel version
make olddefconfig

# Build kernel with maximum parallelism
make -j${NPROC}

# Install kernel image
cp arch/x86/boot/bzImage /boot/vmlinuz-${KERNEL_VER}-lemonos

# Install modules
make modules_install

echo "[SUCCESS] Linux Kernel ${KERNEL_VER} build complete"