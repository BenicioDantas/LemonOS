# Linux From Scratch (LFS) Build Guide

**Version**: 12.2 (2024-11)  
**Last Updated**: 2024-12-01  
**Status**: Phase 0 - Project Foundation

---

## Overview

This guide provides step-by-step instructions for building a Linux From Scratch (LFS) system that will serve as the foundation for PitayaOS. The LFS book is the official reference, and this guide complements it with project-specific instructions.

> **Important**: Read the [LFS Book](https://www.linuxfromscratch.org/lfs/view/12.2/) first. This guide assumes you have read and understood the basic concepts.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Host System Requirements](#host-system-requirements)
3. [Partitioning](#partitioning)
4. [Downloading Sources](#downloading-sources)
5. [Cross Toolchain (Chapter 5-6)](#cross-toolchain-chapter-5-6)
6. [Temporary System (Chapter 7)](#temporary-system-chapter-7)
7. [Final LFS System (Chapter 8)](#final-lfs-system-chapter-8)
8. [System Configuration (Chapter 9-10)](#system-configuration-chapter-9-10)
9. [Bootloader Configuration (Chapter 10)](#bootloader-configuration-chapter-10)
10. [PitayaOS Specifics](#pitayaos-specifics)
11. [Troubleshooting](#troubleshooting)
12. [Build Configuration](#build-configuration)

## Prerequisites

### 1. Read the LFS Book
- Understand the philosophy of building Linux from scratch
- Know the meaning of "host", "target", and "cross-compiler"
- Understand the concept of a "temporary system"

### 2. Verify Your Host System
Ensure your host system meets these minimum requirements:
- Linux kernel 5.10+
- 4+ CPU cores
- 4+ GB RAM
- 50+ GB free disk space
- Basic GNU tools (bash, make, gcc, etc.)
- Internet connectivity for downloading sources

### 3. Install Required Packages
On your host system, install these packages (adapt to your distro):
```bash
# Debian/Ubuntu
sudo apt update
sudo apt install -y build-essential bison flex libncurses5-dev \
    libreadline6-dev libxml2-dev zlib1g-dev libssl-dev \
    libudev-dev libgcrypt-dev libgpgme-dev libelf-dev \
    libcap-dev libattr1-dev libssl-dev libelf-dev libelf++-dev \
    binutils-doc texinfo xz-utils

# Fedora
sudo dnf groupinstall "Development Tools"
sudo dnf install bison flex ncurses-devel readline-devel \
    libxml2-devel zlib-devel libssl-devel libudev-devel \
    libgcrypt-devel libgpgme-devel libelf-devel libcap-devel \
    libattr-devel texinfo xz

# Arch Linux
sudo pacman -S --needed base-devel bison flex ncurses readline \
    zlib xz texinfo libudev libgcrypt libgpgme libelf \
    libcap libattr
```

## Host System Requirements

| Requirement | Minimum | Recommended |
|-------------|---------|-------------|
| CPU | 2 cores | 4+ cores |
| RAM | 4 GB | 8+ GB |
| Disk Space | 20 GB | 50+ GB |
| Filesystem | ext4 or xfs | ext4 with sufficient space |
| Network | Required | Required |
| Time | Synced (NTP) | Synced (NTP) |

## Partitioning

### 1. Target Disk Preparation
- Use a dedicated disk or partition for PitayaOS (not your host system)
- Recommended partition scheme:
  - `/` (root): 30+ GB, ext4 or btrfs
  - `swap`: 4-8 GB, swap
  - `/boot/efi`: 512 MB, FAT32 (for UEFI)
  - Optional: `/home` (separate partition)

### 2. Create Filesystems
```bash
# Example for a 100GB disk
sudo fdisk /dev/sdX  # Create partitions

# Format partitions
sudo mkfs.ext4 /dev/sdX1   # Root partition
sudo mkswap /dev/sdX2      # Swap partition
sudo mkfs.fat32 /dev/sdX3  # EFI system partition

# Mount partitions
sudo mount /dev/sdX1 /mnt
sudo mkdir -p /mnt/boot/efi
sudo mount /dev/sdX3 /mnt/boot/efi
```

### 3. Create Directories
```bash
sudo mkdir -p /mnt/boot/efi/target
sudo mkdir -p /mnt/lfs  # Temporary mount point
```

## Downloading Sources

### 1. Download LFS Sources
```bash
cd /home/paula/pitayaos/lfs-sources
wget https://www.linuxfromscratch.org/lfs/view/12.2/lfs-12.2.0.tar.xz
wget https://www.linuxfromscratch.org/blfs/view/12.2/blfs-12.2.0.tar.xz

# Verify checksums
sha256sum lfs-12.2.0.tar.xz
# Compare with https://www.linuxfromscratch.org/lfs/view/12.2/lfs-12.2.0-sha256sums

wget https://www.linuxfromscratch.org/blfs/view/12.2/blfs-12.2.0-sha256sums
sha256sum blfs-12.2.0.tar.xz
# Compare with blfs-12.2.0-sha256sums
```

### 2. Verify Source Integrity
- Check all downloaded files against their SHA256 sums
- Verify GPG signatures if available
- Never proceed with corrupted downloads

## Cross Toolchain (Chapter 5-6)

### 1. Create /tools Directory
```bash
sudo mkdir -p /mnt/lfs/tools
sudo chown -R $(whoami):$(whoami) /mnt/lfs/tools
```

### 2. Build Binutils (Pass 1)
Follow LFS instructions for binutils. Key points:
- Use target: `x86_64-lfs-linux-gnu`
- Install to `/mnt/lfs/tools`
- Do not install documentation or man pages

### 3. Build GCC (Pass 1)
- Use the newly built binutils
- Configure with: `--target=x86_64-lfs-linux-gnu --prefix=/mnt/lfs/tools --with-slibdir=/mnt/lfs/tools/lib --without-headers`
- Do not install man pages or info documents

### 4. Build Linux Kernel Headers
- Use the cross-compiler
- Install headers to `/mnt/lfs/tools/include`
- Do not build or install the kernel itself

### 5. Build Glibc (First Pass)
- Use the cross-compiler
- Configure with: `--host=x86_64-lfs-linux-gnu --build=x86_64-linux-gnu --prefix=/mnt/lfs/tools --with-headers=/mnt/lfs/tools/include`
- Install to `/mnt/lfs/tools`

### 6. Build GCC (Final Pass)
- Use the newly built glibc
- Configure with: `--target=x86_64-lfs-linux-gnu --prefix=/mnt/lfs/tools --with-slibdir=/mnt/lfs/tools/lib --without-headers --enable-languages=c,c++`
- Install to `/mnt/lfs/tools`

## Temporary System (Chapter 7)

### 1. Create Temporary System
```bash
mkdir -p /mnt/lfs-tmp
cd /mnt/lfs-tmp
tar xf /mnt/lfs-sources/lfs-12.2.0.tar.xz
cd lfs-12.2.0
```

### 2. Prepare for Chroot
```bash
# Create necessary directories
mkdir -p /mnt/lfs-tmp/tools
mkdir -p /mnt/lfs-tmp/etc
mkdir -p /mnt/lfs-tmp/lib
mkdir -p /mnt/lfs-tmp/lib64
mkdir -p /mnt/lfs-tmp/usr
mkdir -p /mnt/lfs-tmp/var
mkdir -p /mnt/lfs-tmp/boot

# Create symlinks as required by LFS
ln -s /tools/lib /mnt/lfs-tmp/lib
ln -s /tools/lib64 /mnt/lfs-tmp/lib64
ln -s /tools/bin /mnt/lfs-tmp/bin
ln -s /tools/include /mnt/lfs-tmp/usr/include
ln -s /tools/lib /mnt/lfs-tmp/usr/lib
ln -s /tools/lib64 /mnt/lfs-tmp/usr/lib64
ln -s /tools/bin /mnt/lfs-tmp/usr/bin

# Create /etc/passwd, /etc/group, /etc/shadow
# (Use LFS instructions for content)
```

### 3. Build Temporary System
Follow LFS Chapter 7 instructions to build:
- coreutils
- bash
- grep
- gawk
- file
- findutils
- make
- patch
- sed
- tar
- xz
- binutils
- gcc
- linux-headers
- glibc

## Final LFS System (Chapter 8)

### 1. Prepare for Final Build
```bash
# Create final system mount point
mkdir -p /mnt/lfs
tar xf /mnt/lfs-sources/lfs-12.2.0.tar.xz -C /mnt/lfs
cd /mnt/lfs/lfs-12.2.0
```

### 2. Create Build Directory
```bash
mkdir build && cd build
```

### 3. Configure and Build
Follow LFS Chapter 8 instructions carefully:
- Configure each package with appropriate `--prefix=/tools`
- Build in the correct order
- Install to `/tools` (which will be the final system root)

### 4. Create /etc/fstab
Example `/etc/fstab` for LFS:
```
# <fs>        <mountpoint>   <type>  <options>           <dump>  <pass>
/dev/sda1     /              ext4    defaults            0 1
/dev/sda2     none           swap    sw                0 0
/dev/sda3     /boot/efi      vfat    umask=0077          0 1
```

## System Configuration (Chapter 9-10)

### 1. Configure fstab
- Set up `/etc/fstab` with correct UUIDs
- Use `noatime` for performance
- Configure swap appropriately

### 2. Set Up Hostname and Hosts
```bash
echo "pitayaos" > /mnt/lfs/etc/hostname
cat << EOF > /mnt/lfs/etc/hosts
127.0.0.1   localhost
127.0.1.1   pitayaos.localdomain pitayaos
EOF
```

### 3. Configure Locale and Timezone
```bash
# Set locale
echo "en_US.UTF-8 UTF-8" >> /mnt/lfs/etc/locale.gen
locale-gen
echo "LANG=\"en_US.UTF-8\"" > /mnt/lfs/etc/default/locale

# Set timezone
ln -sf /usr/share/zoneinfo/America/New_York /mnt/lfs/etc/localtime
echo "America/New_York" > /mnt/lfs/etc/timezone
```

### 4. Create User Accounts
Follow LFS instructions to create users and groups.

### 5. Configure Systemd (PitayaOS Specifics)
- Set up minimal systemd configuration
- Enable essential services:
  - systemd-journald
  - systemd-udevd
  - systemd-networkd (or NetworkManager)
  - systemd-resolved
  - systemd-timesyncd
  - systemd-sysusers

## Bootloader Configuration (Chapter 10)

### 1. Install GRUB
Follow LFS instructions for GRUB installation:
- For UEFI: install to `/boot/efi/EFI/pitayaos/grubx64.efi`
- For BIOS: install to `/boot/grub/i386-pc/core.img`

### 2. Configure GRUB
Example `/etc/grub.d/40_custom` for PitayaOS:
```bash
menuentry "PitayaOS" {
    insmod part_gpt
    insmod ext2
    set root='hd0,1'
    linux /vmlinuz-6.10.x root=UUID=xxxx ro quiet loglevel=3
    initrd /initramfs-6.10.x.img
}
```

## PitayaOS Specifics

### 1. Kernel Configuration
- Enable required drivers:
  - `CONFIG_X86_64=y`
  - `CONFIG_EFI=y`
  - `CONFIG_SYSFS=y`
  - `CONFIG_PROC_FS=y`
  - `CONFIG_SYSV IPC=y`
  - `CONFIG_POSIX_MQUEUE=y`
  - `CONFIG_CROSS_MEMORY_ATTACH=y`
  - `CONFIG_KERNEL_ANONYMOUS_SHSHARED=y`
- Disable unnecessary features:
  - `CONFIG_DEBUG_KERNEL=n`
  - `CONFIG_MODULES_DEBUG=y` → `n`
  - `CONFIG_KGDB=y` → `n`
  - `CONFIG_KASLR=n`

### 2. Initramfs Configuration
- Include essential modules:
  - `ext4`, `xfs`, `btrfs`, `vfat`, `efivarfs`, `fuse`, `tmpfs`, `devtmpfs`
- Include essential tools:
  - `busybox`, `udev`, `systemd`, `cryptsetup`, `fsck`, `lsblk`, `blkid`

### 3. PitayaOS Branding
- Set `/etc/os-release`:
  ```
  NAME="PitayaOS"
  VERSION="0.1.0-alpha"
  ID=pitayaos
  ID_LIKE=debian
  PRETTY_NAME="PitayaOS 0.1.0-alpha"
  VERSION_ID="0.1.0"
  ANSI_COLOR="magenta"
  LOGO="pitaya.png"
  ```
- Create custom theme for LightDM and XFCE

## Troubleshooting

### Common Issues

| Issue | Solution |
|-------|----------|
| "make: command not found" | Install build-essential or equivalent |
| "gcc: command not found" | Install gcc and related packages |
| "cannot find -lxxx" | Ensure libraries are in /tools/lib |
| "permission denied" | Check ownership of /tools and /mnt/lfs |
| "file not found" | Verify download integrity and checksums |
| "build fails at step X" | Check LFS book for error messages and solutions |

### Build Logs
- Keep detailed build logs in `/mnt/lfs/build-logs/`
- Use `script` command to capture terminal output

### Debugging Tips
- Use `echo` statements in build scripts
- Check `dmesg` for kernel errors
- Use `strace` for debugging program execution
- Check `/tmp` and `/var/log` for build logs

## Build Configuration

### 1. Version Manifest
Create `configs/versions.conf` with package versions:
```bash
# Toolchain
BINUTILS_VER=2.43
GCC_VER=14.2.0
GLIBC_VER=2.40
LINUX_VER=6.10.5

# Core System
COREUTILS_VER=9.5
BASH_VER=5.2.32
SYSTEMD_VER=256
UTIL_LINUX_VER=2.40
E2FSPROGS_VER=1.47.1
KMOD_VER=33
PKGCONF_VER=2.3.0

# Kernel
KERNEL_VER=6.10.5

# Desktop (BLFS)
XFCE_VER=4.18
LIGHTDM_VER=1.32.0
```

### 2. Build Scripts
Create build scripts in `/scripts/build/`:
- `build-cross-toolchain.sh`
- `build-temporary-system.sh`
- `build-final-lfs.sh`
- `configure-system.sh`

### 3. Build Environment Setup
```bash
# Create necessary directories
mkdir -p /home/paula/pitayaos/build/{tools,temporary,final}
mkdir -p /home/paula/pitayaos/lfs-sources
mkdir -p /home/paula/pitayaos/configs
```

### 4. Git Ignore Rules
Create `.gitignore` in project root:
```
# Build artifacts
/build/
/lfs-sources/
/overlays/
/build-logs/

# Config files
/configs/versions.conf
/configs/build.conf

# Temporary files
/tmp/
/tmp/*

# IDE files
.vscode/
*.swp
*~

# OS-specific files
.DS_Store
Thumbs.db
```

## Safety Precautions

1. **Never build on your host system** - Always use a dedicated target environment
2. **Verify all downloads** - Checksums and signatures are mandatory
3. **Use separate user accounts** - Build as regular user, use sudo only when necessary
4. **Backup critical data** - Before partitioning or formatting disks
5. **Work in a clean environment** - Avoid mixing host and target tools

## Next Steps

1. Read the LFS Book (chapters 1-5)
2. Prepare your target disk/partition
3. Download and verify all sources
4. Begin building the cross-toolchain (Chapter 5)
5. Follow the LFS instructions step by step

---

## References

- [LFS 12.2 Book](https://www.linuxfromscratch.org/lfs/view/12.2/)
- [BLFS 12.2 Book](https://www.linuxfromscratch.org/blfs/view/12.2/)
- [FHS 3.0 Specification](https://refspecs.linuxfoundation.org/fhs.shtml)
- [systemd Documentation](https://systemd.io/)
- [XFCE Documentation](https://docs.xfce.org/)
- [PitayaOS Architecture Documentation](docs/ARCHITECTURE.md)