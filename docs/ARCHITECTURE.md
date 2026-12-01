# PitayaOS Architecture

**Version**: 0.1.0-alpha  
**Last Updated**: 2024-12-01

---

## Table of Contents

1. [System Overview](#system-overview)
2. [Boot Architecture](#boot-architecture)
3. [Filesystem Hierarchy](#filesystem-hierarchy)
4. [Init System](#init-system)
5. [Service Management](#service-management)
6. [Package Management](#package-management)
7. [Desktop Architecture](#desktop-architecture)
8. [Security Model](#security-model)
9. [Build System](#build-system)
10. [Configuration Management](#configuration-management)

---

## System Overview

PitayaOS follows a **monolithic kernel with modular userspace** architecture, built entirely from source using Linux From Scratch methodology.

```
┌─────────────────────────────────────────────────────────────┐
│                      User Applications                       │
├─────────────────────────────────────────────────────────────┤
│                    Desktop Environment (XFCE)               │
├─────────────────────────────────────────────────────────────┤
│                  Display Server (X11 / Wayland)             │
├─────────────────────────────────────────────────────────────┤
│              System Libraries (glibc, libstdc++, etc.)      │
├─────────────────────────────────────────────────────────────┤
│                    Init System (systemd)                    │
├─────────────────────────────────────────────────────────────┤
│                     Linux Kernel 6.10.x                     │
├─────────────────────────────────────────────────────────────┤
│                      Hardware / Firmware                     │
└─────────────────────────────────────────────────────────────┘
```

### Design Principles

| Principle | Implementation |
|-----------|----------------|
| **Minimalism** | Only essential packages; no bloat |
| **Reproducibility** | Deterministic builds, version-pinned sources |
| **Performance** | Optimized compiler flags, minimal services |
| **Security** | Hardened defaults, least privilege |
| **Simplicity** | Clear separation of concerns, documented configs |

---

## Boot Architecture

### Boot Flow (UEFI + BIOS Compatible)

```
┌──────────────┐
│   Firmware   │  (UEFI BIOS / Legacy BIOS)
└──────┬───────┘
       ▼
┌──────────────┐
│  Bootloader  │  GRUB 2.12 (multiboot2, UEFI, BIOS)
│   (GRUB)     │
└──────┬───────┘
       ▼
┌──────────────┐
│   Kernel     │  Linux 6.10.x + initramfs
│  + Initramfs │
└──────┬───────┘
       ▼
┌──────────────┐
│    Init      │  systemd (PID 1)
└──────┬───────┘
       ▼
┌──────────────┐
│  Early Boot  │  systemd: sysinit.target → basic.target
└──────┬───────┘
       ▼
┌──────────────┐
│  Multi-user  │  systemd: multi-user.target
└──────┬───────┘
       ▼
┌──────────────┐
│  Graphical   │  systemd: graphical.target → LightDM → XFCE
└──────────────┘
```

### Bootloader Configuration

- **GRUB 2.12** with themes support
- **UEFI**: `/boot/efi/EFI/pitayaos/grubx64.efi`
- **BIOS**: `/boot/grub/i386-pc/core.img`
- **Kernel parameters** (optimized):
  ```
  root=UUID=xxxx ro quiet loglevel=3 systemd.show_status=auto
  mitigations=off nowatchdog module_blacklist=pcspkr
  ```

### Initramfs

- **Tool**: `dracut` (minimal, host-independent)
- **Modules**: `base`, `systemd`, `udev`, `filesystems`, `keyboard`, `fsck`
- **Compression**: `zstd` (fast decompression)
- **Size target**: <50 MB

---

## Filesystem Hierarchy

### Layout (FHS 3.0 Compliant)

```
/
├── bin → usr/bin
├── boot/              # Kernel, initramfs, GRUB
│   ├── efi/           # UEFI boot partition (mounted at /boot/efi)
│   ├── grub/
│   ├── vmlinuz-6.10.x
│   └── initramfs-6.10.x.img
├── dev/               # Device nodes (devtmpfs)
├── etc/               # System configuration
│   ├── pitayaos/      # PitayaOS-specific configs
│   ├── systemd/
│   ├── X11/
│   ├── lightdm/
│   ├── xdg/
│   ├── fstab
│   ├── os-release
│   └── hostname
├── home/              # User home directories
├── lib → usr/lib
├── lib64 → usr/lib
├── media/             # Removable media mount points
├── mnt/               # Temporary mount points
├── opt/               # Optional/additional software
├── proc/              # Process info (procfs)
├── root/              # Root home directory
├── run/               # Runtime data (tmpfs)
├── sbin → usr/sbin
├── srv/               # Service data
├── sys/               # Kernel sysfs
├── tmp/               # Temporary files (tmpfs)
├── usr/               # User programs (read-only ideal)
│   ├── bin/           # User binaries
│   ├── lib/           # Libraries
│   ├── libexec/       # Internal executables
│   ├── local/         # Locally compiled software
│   ├── sbin/          # System binaries
│   ├── share/         # Architecture-independent data
│   └── src/           # Kernel source (optional)
└── var/               # Variable data
    ├── cache/
    ├── lib/           # Package manager DB (LPM)
    ├── log/           # Logs (journald + rsyslog)
    ├── mail/
    ├── opt/
    ├── spool/
    └── tmp/
```

### Partition Scheme (Recommended)

| Partition | Mount | FS | Size | Flags |
|-----------|-------|-----|------|-------|
| ESP | `/boot/efi` | FAT32 | 512 MB | boot, esp |
| Root | `/` | ext4 / btrfs | 30+ GB | |
| Swap | `[SWAP]` | swap | 4-8 GB | |
| Home | `/home` | ext4 / btrfs | Remaining | (optional) |

### Btrfs Subvolumes (If Used)

```
@ (root)
├── @home (/home)
├── @var_log (/var/log)
├── @var_cache (/var/cache)
├── @var_lib (/var/lib)
├── @snapshots (snapshots)
└── @opt (/opt)
```

---

## Init System

### systemd 256 Configuration

**Target Configuration:**
```
graphical.target
└── multi-user.target
    └── basic.target
        └── sysinit.target
            ├── local-fs.target
            ├── swap.target
            ├── sysinit.target.wants/
            │   ├── systemd-journald.service
            │   ├── systemd-udevd.service
            │   ├── systemd-tmpfiles-setup.service
            │   └── systemd-sysusers.service
            └── cryptsetup.target
```

### Service Optimization

| Service | Status | Reason |
|---------|--------|--------|
| systemd-journald | **enabled** | Structured logging |
| systemd-udevd | **enabled** | Device management |
| systemd-networkd | **enabled** | Network (minimal) |
| systemd-resolved | **enabled** | DNS resolution |
| systemd-timesyncd | **enabled** | NTP sync |
| systemd-logind | **enabled** | Session management |
| systemd-vconsole-setup | **enabled** | Console setup |
| systemd-modules-load | **enabled** | Kernel modules |
| systemd-sysctl | **enabled** | Kernel parameters |
| systemd-tmpfiles | **enabled** | Temp file management |
| systemd-random-seed | **enabled** | Entropy |
| systemd-backlight | **enabled** | Backlight restore |
| systemd-rfkill | **enabled** | Radio killswitch |
| **Disabled by default** | | |
| systemd-homed | disabled | Not needed |
| systemd-machined | disabled | No containers |
| systemd-portabled | disabled | No portable services |
| systemd-importd | disabled | No image import |

### Boot Performance Targets

| Metric | Target |
|--------|--------|
| Firmware → GRUB | <3s |
| GRUB → Kernel | <2s |
| Kernel → userspace | <5s |
| Userspace → graphical.target | <15s |
| **Total cold boot** | **<25s** |

---

## Service Management

### PitayaOS Service Categories

```
┌────────────────────────────────────────────────────────────┐
│                    Enabled by Default                       │
├────────────────────────────────────────────────────────────┤
│  Core:     systemd-* (journald, udevd, networkd, resolved)  │
│  Auth:     polkit, sudo                                     │
│  Hardware: upower, udisks2, thermald, tlp                  │
│  Graphics: display-manager (lightdm)                        │
│  Audio:    pipewire, wireplumber                            │
│  Net:      NetworkManager, bluetoothd                       │
│  Desktop:  xfce-polkit, xfce-power-manager, xfsettingsd    │
└────────────────────────────────────────────────────────────┘
```

### Service Templates

**Custom PitayaOS Service** (`/etc/systemd/system/pitayaos-firstboot.service`):
```ini
[Unit]
Description=PitayaOS First Boot Setup
ConditionPathExists=!/etc/pitayaos/configured
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/lib/pitayaos/firstboot.sh
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
```

---

## Package Management

### Current: Manual LFS/BLFS Build

- Packages built from source per LFS/BLFS books
- Version manifest in `configs/versions.conf`
- No binary package manager yet

### Future: Pitaya Package Manager (PPM)

**Architecture:**
```
┌─────────────────────────────────────────────────────────────┐
│                         LPM CLI                              │
├─────────────────────────────────────────────────────────────┤
│  Repository Manager  │  Dependency Resolver  │  Transaction │
├─────────────────────────────────────────────────────────────┤
│  Build Sandbox       │  Binary Cache         │  DB (SQLite) │
├─────────────────────────────────────────────────────────────┤
│                    Verification (GPG, SHA256)               │
└─────────────────────────────────────────────────────────────┘
```

**Repository Structure:**
```
pitayaos-repo/
├── core/           # Base system packages
├── desktop/        # XFCE + apps
├── extra/          # Additional software
└── staging/        # Testing packages
```

**Package Format:** `.lpm.zst` (zstd compressed tarball + metadata)

---

## Desktop Architecture

### XFCE 4.18+ Component Diagram

```
┌────────────────────────────────────────────────────────────┐
│                      LightDM (Greeter)                      │
└──────────────────────────┬─────────────────────────────────┘
                           ▼
┌────────────────────────────────────────────────────────────┐
│                    xfce4-session                            │
│  ┌─────────────┐  ┌─────────────┐  ┌────────────────────┐  │
│  │ xfwm4       │  │ xfdesktop   │  │ xfce4-panel        │  │
│  │ (WM + Comp) │  │ (Desktop)   │  │ (Panel + Plugins)  │  │
│  └─────────────┘  └─────────────┘  └────────────────────┘  │
│  ┌─────────────┐  ┌─────────────┐  ┌────────────────────┐  │
│  │ xfsettingsd │  │ xfce4-      │  │ thunar             │  │
│  │ (Settings)  │  │ power-mgr   │  │ (File Manager)     │  │
│  └─────────────┘  └─────────────┘  └────────────────────┘  │
└────────────────────────────────────────────────────────────┘
```

### PitayaOS XFCE Customizations

| Component | Customization |
|-----------|---------------|
| **Theme** | Custom GTK3/4 theme "Dragonfruit-Pitaya" |
| **Icons** | Papirus-Pitaya (Papirus base + pink accents) |
| **Panel** | Centered, minimal, auto-hide option |
| **Desktop** | No icons by default; wallpaper: pitaya gradient |
| **Window Manager** | Rounded corners, subtle shadows |
| **Terminal** | Transparent background, Pitaya color scheme |
| **Notifications** | Top-right, pitaya accent, 5s timeout |
| **App Finder** | Full-screen overlay (rofi-style) |

---

## Security Model

### Kernel Hardening

```bash
# /etc/sysctl.d/99-pitayaos-hardening.conf
kernel.dmesg_restrict = 1
kernel.kptr_restrict = 2
kernel.perf_event_paranoid = 3
kernel.unprivileged_bpf_disabled = 1
kernel.yama.ptrace_scope = 1
vm.mmap_rnd_bits = 32
vm.mmap_rnd_compat_bits = 16
fs.protected_fifos = 2
fs.protected_regular = 2
fs.suid_dumpable = 0
net.core.bpf_jit_harden = 2
```

### Compiler Hardening (GCC 14.2)

```bash
# /etc/portage/make.conf equivalent for LFS
CFLAGS="-O2 -pipe -march=x86-64-v3 -mtune=generic \
  -fstack-protector-strong -fstack-clash-protection \
  -fcf-protection=full -D_FORTIFY_SOURCE=3 \
  -Wformat -Wformat-security -Wp,-D_GLIBCXX_ASSERTIONS"
CXXFLAGS="${CFLAGS}"
LDFLAGS="-Wl,-z,relro,-z,now,-z,pack-relative-relocs \
  -Wl,--as-needed -Wl,-z,noexecstack"
```

### Mandatory Access Control

- **AppArmor** profiles for network-facing services
- **systemd** sandboxing: `PrivateTmp`, `ProtectSystem`, `NoNewPrivileges`

### User Privileges

- Default user in `wheel` group for `sudo`
- No root login (SSH + console)
- Polkit rules for graphical auth

---

## Build System

### LFS Build Phases

```
Phase 1: Host Preparation
├── Verify host requirements
├── Partition target
└── Download sources

Phase 2: Cross Toolchain (Ch 5-6)
├── binutils-pass1 → gcc-pass1 → linux-headers → glibc → libstdc++
└── Result: /tools (cross-compiler)

Phase 3: Temporary System (Ch 7)
├── Build essential packages with /tools
└── Result: $LFS (minimal chroot-ready system)

Phase 4: Final System (Ch 8)
├── Chroot into $LFS
├── Build all packages natively
└── Result: Complete LFS system

Phase 5: System Config (Ch 9-10)
├── fstab, network, locale, users
├── Bootloader (GRUB)
└── Kernel config
```

### Build Configuration

**Version Manifest** (`configs/versions.conf`):
```bash
# Toolchain
BINUTILS_VER=2.43
GCC_VER=14.2.0
GLIBC_VER=2.40
LINUX_VER=6.10.5

# Core
COREUTILS_VER=9.5
BASH_VER=5.2.32
SYSTEMD_VER=256
UTIL_LINUX_VER=2.40
E2FSPROGS_VER=1.47.1
KMOD_VER=33
PKGCONF_VER=2.3.0

# Desktop (BLFS)
XFCE_VER=4.18
LIGHTDM_VER=1.32.0
```

### Parallel Build Optimization

```bash
# /etc/profile.d/pitayaos-build.sh
export MAKEFLAGS="-j$(nproc)"
export NINJAFLAGS="-j$(nproc)"
```

---

## Configuration Management

### Layered Configuration

```
Priority (high → low):
1. /etc/pitayaos/local/     # Machine-specific (gitignored)
2. /etc/pitayaos/           # PitayaOS defaults
3. /etc/                    # Package defaults
4. /usr/lib/                # Upstream defaults
```

### Key Configuration Files

| File | Purpose | Managed By |
|------|---------|------------|
| `/etc/os-release` | OS identification | PitayaOS |
| `/etc/pitayaos/version` | PitayaOS version | Build script |
| `/etc/pitayaos/profile` | Build profile (minimal/desktop) | Build script |
| `/etc/sysctl.d/99-pitayaos.conf` | Kernel parameters | PitayaOS |
| `/etc/systemd/system.conf` | systemd global config | PitayaOS |
| `/etc/environment` | Global environment | PitayaOS |
| `/etc/profile.d/pitayaos.sh` | Shell initialization | PitayaOS |
| `/etc/pacman.conf` → N/A | (PPM will have own config) | - |

### Configuration Validation

```bash
# scripts/validate-config.sh
#!/bin/bash
# Validates all PitayaOS configs before deployment
check_os_release() { ... }
check_fstab() { ... }
check_grub() { ... }
check_systemd() { ... }
```

---

## Performance Targets

| Metric | Target | Measurement |
|--------|--------|-------------|
| Cold boot (firmware → desktop) | <30s | `systemd-analyze` |
| Idle RAM (XFCE loaded) | <2 GB | `free -h` |
| Process count (idle) | <150 | `ps aux \| wc -l` |
| ISO size | <4 GB | `ls -lh` |
| Package install (LPM) | <5s/pkg | Benchmark |
| Build reproducibility | 100% | Bit-for-bit |

---

## Future Extensibility

### Planned Architecture Additions

1. **Immutable Root** - Btrfs snapshots + overlayfs for atomic updates
2. **Container Runtime** - podman/docker support via LPM
3. **Flatpak Integration** - For proprietary apps
4. **Secure Boot** - shim + GRUB + kernel signing
5. **A/B Updates** - Dual-root partitions for safe upgrades

---

## References

- [LFS 12.2 Book](https://www.linuxfromscratch.org/lfs/view/12.2/)
- [BLFS Book](https://www.linuxfromscratch.org/blfs/view/stable/)
- [FHS 3.0](https://refspecs.linuxfoundation.org/fhs.shtml)
- [systemd Documentation](https://systemd.io/)
- [XFCE Documentation](https://docs.xfce.org/)