# PitayaOS Development Roadmap

**Version**: 0.1.0-alpha  
**Last Updated**: 2024-12-01  
**Status**: Phase 0 - Project Foundation

---

## Phase Overview

| Phase | Name | Status | Target |
|-------|------|--------|--------|
| 0 | Project Foundation | 🔄 In Progress | Week 1 |
| 1 | LFS Base System | ⏳ Planned | Weeks 2-4 |
| 2 | System Configuration | ⏳ Planned | Weeks 5-6 |
| 3 | XFCE Desktop Environment | ⏳ Planned | Weeks 7-9 |
| 4 | Essential Applications | ⏳ Planned | Weeks 10-12 |
| 5 | Pitaya Package Manager (PPM) | ⏳ Planned | Weeks 13-16 |
| 6 | ISO Creation & Testing | ⏳ Planned | Weeks 17-18 |
| 7 | Alpha Release | ⏳ Planned | Week 19 |

---

## Phase 0: Project Foundation (Current)

### Objectives
- [x] Create professional project structure
- [x] Write README.md
- [x] Write ROADMAP.md
- [x] Write ARCHITECTURE.md
- [x] Write CHANGELOG.md
- [x] Create environment verification script
- [x] Document LFS build process
- [x] Set up Git repository with proper .gitignore
- [ ] Define package version manifest
- [ ] Create build configuration templates

### Deliverables
- Organized repository structure
- Complete documentation baseline
- Verified build environment
- Version-controlled configuration

---

## Phase 1: LFS Base System

### Objectives
- [ ] Prepare host system (verify requirements)
- [ ] Partition target disk/image
- [ ] Download and verify all source packages
- [ ] Build cross-compilation toolchain (Chapter 5-6)
- [ ] Build temporary system (Chapter 7)
- [ ] Chroot into temporary system
- [ ] Build final LFS system (Chapter 8)
- [ ] Configure system (Chapter 9)
- [ ] Make system bootable (Chapter 10)

### Key Packages (LFS 12.2 / 2024-11 baseline)
| Package | Version | Status |
|---------|---------|--------|
| Linux Kernel | 6.10.x | ⏳ |
| glibc | 2.40 | ⏳ |
| GCC | 14.2.0 | ⏳ |
| binutils | 2.43 | ⏳ |
| coreutils | 9.5 | ⏳ |
| bash | 5.2.32 | ⏳ |
| systemd | 256 | ⏳ |
| util-linux | 2.40 | ⏳ |
| e2fsprogs | 1.47.1 | ⏳ |
| kmod | 33 | ⏳ |
| pkgconf | 2.3.0 | ⏳ |

### Risks
- Host system compatibility issues
- Toolchain bootstrap failures
- Package version conflicts
- Build time (8-24 hours typical)

---

## Phase 2: System Configuration

### Objectives
- [ ] Configure `/etc/fstab`
- [ ] Set up networking (systemd-networkd / NetworkManager)
- [ ] Configure locale, timezone, hostname
- [ ] Set up user accounts and sudo
- [ ] Configure systemd services
- [ ] Set up logging (systemd-journald)
- [ ] Configure kernel parameters (sysctl)
- [ ] Set up periodic maintenance (cron/timers)

### PitayaOS Customizations
- [ ] Minimal service set (target: <50 services)
- [ ] Optimized boot parameters
- [ ] Custom kernel config (lean, no debug)
- [ ] PitayaOS branding (/etc/os-release, /etc/issue)

---

## Phase 3: XFCE Desktop Environment

### Objectives
- [ ] Build XFCE 4.18+ from source (BLFS)
- [ ] Configure XFCE for PitayaOS branding
- [ ] Custom theme: "Dragonfruit Pitaya" (light/pink accents, dark base)
- [ ] LightDM configuration with PitayaOS greeter
- [ ] Panel layout: minimal, centered
- [ ] Window manager: xfwm4 with compositing
- [ ] File manager: Thunar with custom actions
- [ ] Terminal: XFCE Terminal with PitayaOS profile

### Target Applications
| Component | Package | Version |
|-----------|---------|---------|
| Desktop | xfce4-panel, xfdesktop, xfwm4 | 4.18+ |
| Settings | xfce4-settings | 4.18+ |
| Session | xfce4-session | 4.18+ |
| Terminal | xfce4-terminal | 1.1.x |
| File Manager | thunar | 4.18+ |
| App Finder | xfce4-appfinder | 4.18+ |
| Power Manager | xfce4-power-manager | 4.18+ |
| Screensaver | xfce4-screensaver | 4.18+ |
| Notification | xfce4-notifyd | 0.8.x |
| Display Manager | lightdm + lightdm-gtk-greeter | 1.32+ |

### Theme Specifications
- **Primary**: #E04080 (Pitaya Pink)
- **Secondary**: #1A1A1A (Charcoal Dark)
- **Accent**: #D02060 (Deep Pitaya)
- **Background**: #0D0D0D (Near Black)
- **Surface**: #1E1E1E (Elevated Dark)
- **Text Primary**: #F5F5F5
- **Text Secondary**: #A0A0A0

---

## Phase 4: Essential Applications

### Core Utilities
- [ ] File manager: Thunar (included in XFCE)
- [ ] Terminal: XFCE Terminal (included in XFCE)
- [ ] Text editor: mousepad / micro
- [ ] Archive manager: xarchiver / file-roller
- [ ] Image viewer: ristretto
- [ ] PDF viewer: atril / zathura
- [ ] Calculator: galculator
- [ ] Screenshot: xfce4-screenshooter

### System Tools
- [ ] Process monitor: htop / btop
- [ ] Disk usage: ncdu / baobab
- [ ] Network: network-manager-applet
- [ ] Bluetooth: blueman
- [ ] Audio: pavucontrol (PulseAudio) / pipewire tools

### Development (Optional for Alpha)
- [ ] git
- [ ] vim / neovim
- [ ] build-essential equivalents (gcc, make, pkgconf)

### Target: <2GB RAM at Idle
| Component | Est. RAM |
|-----------|----------|
| Kernel + init | ~200 MB |
| systemd | ~50 MB |
| XFCE Desktop | ~300 MB |
| X Server | ~150 MB |
| Applications | ~200 MB |
| **Total** | **~900 MB** ✓ |

---

## Phase 5: Pitaya Package Manager (PPM)

### Design Goals
- **Simple**: Minimal commands, clear output
- **Fast**: Parallel downloads, binary packages
- **Reproducible**: Content-addressable, locked dependencies
- **Safe**: Sandboxed builds, signature verification
- **LFS-native**: Works with LFS/ BLFS workflows

### Architecture
```
ppm/
├── cli/              # Command-line interface
├── core/             # Package resolution, transaction engine
├── repo/             # Repository management
├── build/            # Source build sandbox
├── verify/           # Signature, checksum verification
└── db/               # Local package database (sqlite)
```

### Commands (Planned)
```bash
ppm install <pkg>        # Install package
ppm remove <pkg>         # Remove package
ppm update               # Update package database
ppm upgrade              # Upgrade all packages
ppm search <query>       # Search packages
ppm info <pkg>           # Show package info
ppm build <recipe>       # Build from source recipe
ppm verify <pkg>         # Verify installed package
ppm list                 # List installed packages
ppm clean                # Clean cache
```

### Package Recipe Format (YAML)
```yaml
name: "package-name"
version: "1.0.0"
description: "Short description"
license: "MIT"
homepage: "https://..."
dependencies:
  - "dep1>=1.0"
  - "dep2"
build_dependencies:
  - "gcc"
  - "make"
source:
  url: "https://.../package-1.0.0.tar.gz"
  sha256: "..."
build: |
  ./configure --prefix=/usr
  make -j$(nproc)
  make DESTDIR=$PKGDIR install
```

### Milestones
- [ ] M1: CLI skeleton with subcommands
- [ ] M2: Repository index parsing
- [ ] M3: Dependency resolution (SAT solver)
- [ ] M4: Binary package creation/install
- [ ] M5: Source build sandbox
- [ ] M6: Signature verification
- [ ] M7: Integration with PitayaOS base

---

## Phase 6: ISO Creation & Testing

### Objectives
- [ ] Create bootable ISO (xorriso / grub-mkrescue)
- [ ] UEFI + BIOS compatibility
- [ ] Live boot environment
- [ ] Graphical installer (Calamares or custom)
- [ ] Automated testing (VM boot, smoke tests)
- [ ] Performance benchmarking

### Test Matrix
| Test | Target |
|------|--------|
| Boot time (cold) | <30 seconds |
| Boot time (warm) | <15 seconds |
| Idle RAM (desktop) | <2 GB |
| ISO size | <4 GB |
| Install time | <10 minutes |

---

## Phase 7: Alpha Release (v0.1.0-alpha)

### Release Criteria
- [ ] Boots successfully on real hardware (min. 3 configs)
- [ ] Boots in VM (VirtualBox, QEMU, VMware)
- [ ] XFCE desktop loads without errors
- [ ] Network works (wired + wifi)
- [ ] Essential apps launch
- [ ] PPM installs/removes packages
- [ ] No critical bugs
- [ ] Documentation complete

### Release Artifacts
- `pitayaos-0.1.0-alpha-x86_64.iso` - Bootable live/install ISO
- `pitayaos-0.1.0-alpha-x86_64.iso.sha256` - Checksum
- `pitayaos-0.1.0-alpha-x86_64.iso.sig` - GPG signature
- Source tarball
- Build logs

---

## Future Phases (Post-Alpha)

### v0.2.0 - Beta
- PPM fully functional with official repo
- More hardware support
- Installer improvements
- Additional applications

### v0.3.0 - Release Candidate
- Stability hardening
- Security audit
- Performance optimization
- Internationalization (i18n)

### v1.0.0 - Stable
- Long-term support
- Official package repository
- Documentation portal
- Community infrastructure

---

## Dependencies & Blockers

### External Dependencies
- LFS Book updates (track stable branch)
- BLFS Book for desktop packages
- Upstream package releases
- Host system toolchain

### Internal Blockers
- Build environment setup (Phase 0)
- Time availability for long builds
- Hardware for testing

---

## Success Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| Boot time | <30s | systemd-analyze |
| Idle RAM | <2GB | free -h (desktop loaded) |
| Process count | <150 | ps aux \| wc -l |
| ISO size | <4GB | ls -lh |
| Build reproducibility | 100% | Bit-for-bit identical builds |
| Test coverage | >80% | Automated test suite |

---

## Notes

- All timelines are estimates; LFS builds are time-consuming
- Parallel work possible: documentation while building
- Weekly sync recommended to track progress
- Flexibility: phases may overlap or reorder based on learnings