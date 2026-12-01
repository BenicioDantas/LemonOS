#!/usr/bin/env bash
# PitayaOS LFS - Build Linux Kernel
# Capítulo 8.3 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building Linux Kernel - Chapter 8.3"

# Create build directory
mkdir -p "${BUILD_DIR}/linux"
cd "${BUILD_DIR}/linux"

# Copy PitayaOS kernel config
cp /home/paula/pitayaos/configs/kernel-config-x86_64 .config

# Make olddefconfig to sync with current kernel version
make olddefconfig

# Build kernel with maximum parallelism
make -j${NPROC}

# Install kernel image
cp arch/x86/boot/bzImage /boot/vmlinuz-${KERNEL_VER}-pitayaos

# Install modules
make modules_install

echo "[SUCCESS] Linux Kernel ${KERNEL_VER} build complete"