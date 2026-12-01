#!/usr/bin/env bash
# PitayaOS LFS - Build GRUB
# Capítulo 10.3 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

echo "[INFO] Building GRUB - Capítulo 10.3"

# Create build directory
mkdir -p "${BUILD_DIR}/grub"
cd "${BUILD_DIR}/grub"

# Configure GRUB
../${LFS_SOURCES}/grub-${GRUB_VER}/configure \
    --prefix=/usr \
    --sbindir=/usr/sbin \
    --disable-grub-mkfont \
    --disable-grub-mount \
    --with-platform=efi \
    --target=x86_64-efi \
    --with-bootdir=/boot/efi/pitayaos \
    --with-included-gettext \
    --enable-nls \
    --enable-cache-file \
    --enable-default-theme=solarized \
    --disable-silent-rules

# Build with maximum parallelism
make -j${NPROC}

# Install
make install

# Install EFI files
mkdir -p /boot/efi/EFI/pitayaos
cp grubx64.efi /boot/efi/EFI/pitayaos/

# Create GRUB config
cat << 'EOF' > /boot/grub/grub.cfg
set timeout=5
set default=0

menuentry "PitayaOS" {
    insmod part_gpt
    insmod ext2
    set root='hd0,gpt1'
    linux /vmlinuz-6.10.5-pitayaos root=UUID=XXXXXXXXXXXXXXXX ro quiet loglevel=3
    initrd /initramfs-pitayaos.img
}
EOF

echo "[SUCCESS] GRUB build complete"