#!/usr/bin/env bash
# PitayaOS ISO Builder
# Creates bootable ISO with GRUB (UEFI + BIOS)
# Version: 0.1.0

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Load versions
source /home/paula/pitayaos/configs/versions.conf 2>/dev/null || true
source /home/paula/pitayaos/configs/build.conf 2>/dev/null || true

LFS=${LFS:-/mnt/lfs}
ISO_DIR=${ISO_DIR:-/home/paula/pitayaos/build/iso}
OUTPUT_ISO=${OUTPUT_ISO:-/home/paula/pitayaos/pitayaos-${PITAYAOS_VERSION}-x86_64.iso}

# Try to load disk UUIDs
DISK_INFO_FILE="/tmp/pitayaos-disk-info.sh"
ROOT_UUID=""
EFI_UUID=""
BOOT_UUID=""
if [[ -f "$DISK_INFO_FILE" ]]; then
    source "$DISK_INFO_FILE"
    info "Carregado UUIDs do disco: ROOT=${ROOT_UUID:-none}, EFI=${EFI_UUID:-none}, BOOT=${BOOT_UUID:-none}"
fi

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  PitayaOS ISO Builder                  ${NC}"
echo -e "${BLUE}  Version: ${PITAYAOS_VERSION}                   ${NC}"
echo -e "${BLUE}========================================${NC}"
echo

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }

check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Este script deve ser executado como root"
    fi
}

# Create ISO directory structure
create_iso_structure() {
    info "Criando estrutura do ISO..."

    rm -rf "${ISO_DIR}"
    mkdir -p "${ISO_DIR}/boot/grub"
    mkdir -p "${ISO_DIR}/boot/efi/EFI/pitayaos"
    mkdir -p "${ISO_DIR}/boot/efi/EFI/BOOT"
    mkdir -p "${ISO_DIR}/EFI/BOOT"

    success "Estrutura criada em ${ISO_DIR}"
}

# Copy kernel and initramfs
copy_boot_files() {
    info "Copiando kernel e initramfs..."

    # Kernel
    if [[ -f "/boot/vmlinuz-${KERNEL_VER}-pitayaos" ]]; then
        cp "/boot/vmlinuz-${KERNEL_VER}-pitayaos" "${ISO_DIR}/boot/vmlinuz"
        success "Kernel copiado"
    else
        error "Kernel não encontrado: /boot/vmlinuz-${KERNEL_VER}-pitayaos"
    fi

    # Initramfs (create if needed)
    if [[ -f "/boot/initramfs-${KERNEL_VER}-pitayaos.img" ]]; then
        cp "/boot/initramfs-${KERNEL_VER}-pitayaos.img" "${ISO_DIR}/boot/initramfs.img"
    else
        warn "Initramfs não encontrado - criando básico..."
        create_initramfs
    fi

    success "Arquivos de boot copiados"
}

# Create basic initramfs
create_initramfs() {
    info "Criando initramfs básico..."

    local INITRAMFS_DIR="/tmp/initramfs-$$"
    mkdir -p "${INITRAMFS_DIR}"/{bin,sbin,etc,proc,sys,dev,run,usr/bin,usr/sbin,lib,lib64}

    # Busybox for basic tools
    if command -v busybox &>/dev/null; then
        cp "$(which busybox)" "${INITRAMFS_DIR}/bin/"
        for cmd in sh mount umount switch_root mkdir mknod cat ls; do
            ln -s busybox "${INITRAMFS_DIR}/bin/${cmd}"
        done
    fi

    # Copy essential modules
    mkdir -p "${INITRAMFS_DIR}/lib/modules/${KERNEL_VER}-pitayaos"
    cp -r "/lib/modules/${KERNEL_VER}-pitayaos/kernel/fs" "${INITRAMFS_DIR}/lib/modules/${KERNEL_VER}-pitayaos/" 2>/dev/null || true
    cp -r "/lib/modules/${KERNEL_VER}-pitayaos/kernel/drivers/block" "${INITRAMFS_DIR}/lib/modules/${KERNEL_VER}-pitayaos/" 2>/dev/null || true
    cp -r "/lib/modules/${KERNEL_VER}-pitayaos/kernel/drivers/nvme" "${INITRAMFS_DIR}/lib/modules/${KERNEL_VER}-pitayaos/" 2>/dev/null || true

    # Create init script
    cat > "${INITRAMFS_DIR}/init" << 'EOF'
#!/bin/busybox sh
mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev

# Load essential modules
modprobe ext4 2>/dev/null
modprobe btrfs 2>/dev/null
modprobe vfat 2>/dev/null
modprobe nvme 2>/dev/null
modprobe ahci 2>/dev/null
modprobe usb_storage 2>/dev/null

# Wait for devices
sleep 3

# Mount root
ROOT_UUID="ROOT_UUID_PLACEHOLDER"
ROOT_DEV="/dev/disk/by-uuid/${ROOT_UUID}"

mkdir -p /root
mount "${ROOT_DEV}" /root

# Switch root
exec switch_root /root /sbin/init
EOF

    chmod +x "${INITRAMFS_DIR}/init"

    # Create initramfs
    cd "${INITRAMFS_DIR}"
    find . | cpio -o -H newc | zstd -c > "/boot/initramfs-${KERNEL_VER}-pitayaos.img"
    cp "/boot/initramfs-${KERNEL_VER}-pitayaos.img" "${ISO_DIR}/boot/initramfs.img"

    # Cleanup
    cd /
    rm -rf "${INITRAMFS_DIR}"

    # Replace UUID placeholder in initramfs (would need to recreate)
    warn "Initramfs criado - UUID da root precisa ser configurado"
}

# Create GRUB config
create_grub_config() {
    info "Criando configuração do GRUB..."

    local root_uuid="${ROOT_UUID:-ROOT_UUID_PLACEHOLDER}"

    cat > "${ISO_DIR}/boot/grub/grub.cfg" << EOF
set timeout=5
set default=0
set gfxmode=auto
set gfxpayload=keep

insmod part_gpt
insmod part_msdos
insmod ext2
insmod fat
insmod efi_gop
insmod efi_uga
insmod video_bochs
insmod video_cirrus
insmod font
insmod gfxterm
insmod png

# PitayaOS Theme
if loadfont /boot/grub/fonts/unicode.pf2 ; then
    set gfxmode=1024x768
    insmod gfxterm
    terminal_output gfxterm
fi

menuentry "PitayaOS ${PITAYAOS_VERSION}" {
    echo "Carregando PitayaOS..."
    linux /boot/vmlinuz root=UUID=${root_uuid} ro quiet loglevel=3 mitigations=off nowatchdog module_blacklist=pcspkr
    initrd /boot/initramfs.img
}

menuentry "PitayaOS ${PITAYAOS_VERSION} (Recovery)" {
    echo "Carregando PitayaOS (Recovery)..."
    linux /boot/vmlinuz root=UUID=${root_uuid} ro single
    initrd /boot/initramfs.img
}

menuentry "UEFI Firmware Settings" {
    fwsetup
}
EOF

    success "GRUB config criado"
}

# Copy GRUB EFI binaries
copy_grub_efi() {
    info "Copiando GRUB EFI..."

    # GRUB x86_64-efi
    if [[ -f "/usr/lib/grub/x86_64-efi/grubx64.efi" ]]; then
        cp "/usr/lib/grub/x86_64-efi/grubx64.efi" "${ISO_DIR}/boot/efi/EFI/pitayaos/grubx64.efi"
        cp "/usr/lib/grub/x86_64-efi/grubx64.efi" "${ISO_DIR}/boot/efi/EFI/BOOT/BOOTX64.EFI"
        cp "/usr/lib/grub/x86_64-efi/grubx64.efi" "${ISO_DIR}/EFI/BOOT/BOOTX64.EFI"
        success "GRUB EFI copiado"
    else
        warn "GRUB EFI não encontrado em /usr/lib/grub/x86_64-efi/"
    fi

    # Copy GRUB modules
    mkdir -p "${ISO_DIR}/boot/grub/x86_64-efi"
    cp -r /usr/lib/grub/x86_64-efi/*.mod "${ISO_DIR}/boot/grub/x86_64-efi/" 2>/dev/null || true
    cp /usr/lib/grub/x86_64-efi/*.lst "${ISO_DIR}/boot/grub/x86_64-efi/" 2>/dev/null || true
    cp /usr/lib/grub/x86_64-efi/command.lst "${ISO_DIR}/boot/grub/x86_64-efi/" 2>/dev/null || true
}

# Copy GRUB BIOS files
copy_grub_bios() {
    info "Copiando GRUB BIOS..."

    # Create i386-pc directory for BIOS boot
    mkdir -p "${ISO_DIR}/boot/grub/i386-pc"

    # Copy GRUB BIOS modules
    if [[ -d "/usr/lib/grub/i386-pc" ]]; then
        cp -r /usr/lib/grub/i386-pc/* "${ISO_DIR}/boot/grub/i386-pc/" 2>/dev/null || true
        success "GRUB BIOS copiado"
    else
        warn "GRUB BIOS não encontrado em /usr/lib/grub/i386-pc/"
    fi
}

# Build ISO with xorriso
build_iso() {
    info "Construindo ISO com xorriso..."

    xorriso -as mkisofs \
        -iso-level 3 \
        -full-iso9660-filenames \
        -volid "PITAYAOS_${PITAYAOS_VERSION}" \
        -appid "PitayaOS ${PITAYAOS_VERSION}" \
        -publisher "PitayaOS Project" \
        -preparer "Built with xorriso" \
        -eltorito-boot boot/grub/i386-pc/eltorito.img \
        -eltorito-catalog boot/grub/boot.cat \
        -no-emul-boot \
        -boot-load-size 4 \
        -boot-info-table \
        --eltorito-alt-boot \
        -eltorito-platform efi \
        -eltorito-boot boot/efi/EFI/pitayaos/grubx64.efi \
        -no-emul-boot \
        -isohybrid-gpt-basdat \
        -output "${OUTPUT_ISO}" \
        "${ISO_DIR}"

    success "ISO criada: ${OUTPUT_ISO}"
}

# Generate checksums
generate_checksums() {
    info "Gerando checksums..."

    cd "$(dirname "${OUTPUT_ISO}")"
    sha256sum "$(basename "${OUTPUT_ISO}")" > "$(basename "${OUTPUT_ISO}").sha256"

    cat "$(basename "${OUTPUT_ISO}").sha256"
    success "SHA256 gerado"
}

# Main
main() {
    check_root

    create_iso_structure
    copy_boot_files
    create_grub_config
    copy_grub_efi
    copy_grub_bios
    build_iso
    generate_checksums

    echo
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  ISO PRONTA!                          ${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo -e "${CYAN}Arquivo:${NC} ${OUTPUT_ISO}"
    echo -e "${CYAN}SHA256:${NC} $(cat "${OUTPUT_ISO}.sha256" | awk '{print $1}')"
    echo
    echo "Para testar na VM (UEFI):"
    echo "  qemu-system-x86_64 -cdrom ${OUTPUT_ISO} -m 2G -enable-kvm -bios /usr/share/ovmf/OVMF.fd"
    echo
    echo "Para testar na VM (BIOS):"
    echo "  qemu-system-x86_64 -cdrom ${OUTPUT_ISO} -m 2G -enable-kvm"
    echo
    echo "Para gravar em USB:"
    echo "  sudo dd if=${OUTPUT_ISO} of=/dev/sdX bs=4M status=progress && sync"
}

main "$@"