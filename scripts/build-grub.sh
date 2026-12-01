#!/usr/bin/env bash
# LemonOS LFS - Build GRUB
# Capítulo 10.3 do LFS 12.2
# Version: 0.1.0

set -euo pipefail

# Load versions
source /home/paula/lemonos/configs/versions.conf
source /home/paula/lemonos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/lemonos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/lemonos/build}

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
    --with-bootdir=/boot/efi/lemonos \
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
mkdir -p /boot/efi/EFI/lemonos
cp grubx64.efi /boot/efi/EFI/lemonos/

# Create GRUB config
cat << 'EOF' > /boot/grub/grub.cfg
set timeout=5
set default=0

menuentry "LemonOS" {
    insmod part_gpt
    insmod ext2
    set root='hd0,gpt1'
    linux /vmlinuz-6.10.5-lemonos root=UUID=XXXXXXXXXXXXXXXX ro quiet loglevel=3
    initrd /initramfs-lemonos.img
}
EOF

echo "[SUCCESS] GRUB build complete"