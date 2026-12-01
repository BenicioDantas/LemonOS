# LemonOS Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased] - Development

### Added
- Initial project structure and documentation
- Professional directory layout (docs, scripts, configs, packages, build, src, tools, overlays, lfs-sources)
- README.md with project overview and quick start guide
- ROADMAP.md with 7-phase development plan
- ARCHITECTURE.md with system design documentation
- Environment verification script (`scripts/verify-environment.sh`)
- LFS build guide documentation (`docs/LFS_BUILD_GUIDE.md`)
- Version manifest template (`configs/versions.conf`)
- Build configuration templates
- Git ignore rules for build artifacts

### Changed
- N/A (initial commit)

### Deprecated
- N/A

### Removed
- N/A

### Fixed
- N/A

### Security
- N/A

---

## [0.1.0-alpha] - 2024-12-01 (Planned)

### Added
- LFS base system (Chapter 5-10)
- systemd 256 init system
- Linux kernel 6.10.x with custom config
- GRUB 2.12 bootloader (UEFI + BIOS)
- XFCE 4.18 desktop environment
- LightDM display manager with custom greeter
- Essential applications (terminal, file manager, editor, viewer)
- LemonOS branding (theme, icons, wallpapers)
- `/etc/os-release` and identity files
- First-boot configuration service

### Changed
- N/A

### Deprecated
- N/A

### Removed
- N/A

### Fixed
- N/A

### Security
- Kernel hardening parameters
- Compiler hardening flags (FORTIFY_SOURCE=3, CFI, stack protection)
- systemd service sandboxing
- AppArmor profiles for network services

---

## Version History Template

### [X.Y.Z] - YYYY-MM-DD

#### Added
- New features

#### Changed
- Changes in existing functionality

#### Deprecated
- Soon-to-be removed features

#### Removed
- Now removed features

#### Fixed
- Bug fixes

#### Security
- Vulnerability fixes

---

## Release Checklist

For each release:

- [ ] Update version in `configs/versions.conf`
- [ ] Update `CHANGELOG.md` with release notes
- [ ] Tag release: `git tag -a vX.Y.Z -m "Release vX.Y.Z"`
- [ ] Build ISO and verify
- [ ] Generate checksums (SHA256)
- [ ] Sign artifacts (GPG)
- [ ] Publish release notes
- [ ] Update documentation if needed

---

## Commit Message Convention

Following [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

### Types

| Type | Description |
|------|-------------|
| `feat` | New feature |
| `fix` | Bug fix |
| `docs` | Documentation only |
| `style` | Formatting, no code change |
| `refactor` | Code restructuring |
| `perf` | Performance improvement |
| `test` | Adding tests |
| `build` | Build system changes |
| `ci` | CI configuration |
| `chore` | Maintenance |

### Examples

```
feat(lpm): add dependency resolution algorithm
fix(boot): resolve GRUB UEFI timeout issue
docs(arch): update filesystem hierarchy diagram
refactor(scripts): modularize environment verification
perf(kernel): enable CONFIG_OPTIMIZE_INLINING
build(lfs): update GCC to 14.2.0
```

---

## Package Version Tracking

Tracked in `configs/versions.conf`:

### Toolchain
| Package | Version | LFS Chapter | Updated |
|---------|---------|-------------|---------|
| binutils | 2.43 | 5.2 | 2024-12-01 |
| gcc | 14.2.0 | 5.4, 6.2 | 2024-12-01 |
| linux-headers | 6.10.5 | 5.3 | 2024-12-01 |
| glibc | 2.40 | 5.7, 6.9 | 2024-12-01 |
| libstdc++ | 14.2.0 | 6.3 | 2024-12-01 |

### Core System
| Package | Version | LFS Chapter | Updated |
|---------|---------|-------------|---------|
| m4 | 1.4.19 | 8.3 | 2024-12-01 |
| ncurses | 6.5 | 8.4 | 2024-12-01 |
| bash | 5.2.32 | 8.5 | 2024-12-01 |
| coreutils | 9.5 | 8.6 | 2024-12-01 |
| diffutils | 3.10 | 8.7 | 2024-12-01 |
| file | 5.45 | 8.8 | 2024-12-01 |
| findutils | 4.9.0 | 8.9 | 2024-12-01 |
| gawk | 5.3.1 | 8.10 | 2024-12-01 |
| grep | 3.11 | 8.11 | 2024-12-01 |
| gzip | 1.13 | 8.12 | 2024-12-01 |
| make | 4.4.1 | 8.13 | 2024-12-01 |
| patch | 2.7.6 | 8.14 | 2024-12-01 |
| sed | 4.9 | 8.15 | 2024-12-01 |
| tar | 1.35 | 8.16 | 2024-12-01 |
| xz | 5.6.2 | 8.17 | 2024-12-01 |
| binutils | 2.43 | 8.18 | 2024-12-01 |
| gcc | 14.2.0 | 8.19 | 2024-12-01 |
| systemd | 256 | 8.21 | 2024-12-01 |
| dbus | 1.14.10 | 8.22 | 2024-12-01 |
| util-linux | 2.40 | 8.63 | 2024-12-01 |
| e2fsprogs | 1.47.1 | 8.64 | 2024-12-01 |
| kmod | 33 | 8.65 | 2024-12-01 |
| pkgconf | 2.3.0 | 8.71 | 2024-12-01 |

### Kernel
| Package | Version | LFS Chapter | Updated |
|---------|---------|-------------|---------|
| Linux | 6.10.5 | 8.3 | 2024-12-01 |

### Bootloader
| Package | Version | LFS Chapter | Updated |
|---------|---------|-------------|---------|
| GRUB | 2.12 | 10.3 | 2024-12-01 |

### Desktop (BLFS)
| Package | Version | BLFS Chapter | Updated |
|---------|---------|--------------|---------|
| XFCE | 4.18 | - | 2024-12-01 |
| LightDM | 1.32.0 | - | 2024-12-01 |
| PipeWire | 1.2.0 | - | 2024-12-01 |
| NetworkManager | 1.48.0 | - | 2024-12-01 |

---

## Known Issues

### Current (Pre-Alpha)
- [ ] No build system yet - manual LFS process
- [ ] No package manager - all software built from source
- [ ] No installer - manual partitioning required
- [ ] Limited hardware testing
- [ ] No secure boot support

### Tracking
Issues are tracked in the project issue tracker (to be set up).