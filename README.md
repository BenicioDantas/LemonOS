# PitayaOS

**PitayaOS** is an independent Linux distribution built from scratch using **Linux From Scratch (LFS)** methodology. Designed for performance, lightweight footprint, and simplicity with a minimalist, elegant visual identity inspired by the dragon fruit (pitaya).

## Overview

| Property | Value |
|----------|-------|
| **Name** | PitayaOS |
| **Version** | 0.1.0-alpha |
| **Kernel** | Linux |
| **Base** | Linux From Scratch (LFS) |
| **Architecture** | x86_64 |
| **Desktop Environment** | XFCE (customized) |
| **Package Manager** | Pitaya Package Manager (PPM) - planned |

## Design Goals

- **Memory Target**: ≤ 2 GB RAM at idle with desktop loaded
- **Fast Boot**: Optimized initialization sequence
- **Minimal Processes**: Few background services
- **Stability**: Rock-solid, reproducible builds
- **Essential Applications**: Curated default software selection
- **Future**: Custom package manager (PPM)

## Project Structure

```
pitayaos/
├── docs/              # Documentation
├── scripts/           # Build and automation scripts
├── configs/           # System configuration files
├── packages/          # Package definitions (future PPM)
├── build/             # Build artifacts (gitignored)
├── src/               # Source code for custom tools
├── tools/             # Build tools and utilities
├── overlays/          # Filesystem overlays for target system
│   ├── etc/
│   ├── usr/
│   ├── var/
│   └── boot/
└── lfs-sources/       # Downloaded LFS source packages (gitignored)
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md) - System architecture and design decisions
- [Roadmap](docs/ROADMAP.md) - Development roadmap and milestones
- [Changelog](docs/CHANGELOG.md) - Version history
- [LFS Build Guide](docs/LFS_BUILD_GUIDE.md) - Step-by-step LFS build instructions

## Getting Started

### Prerequisites

- A Linux host system (or WSL2 on Windows) with:
  - bash 3.2+
  - binutils 2.40+
  - gcc 13.2+
  - glibc 2.38+
  - make 4.4+
  - Other LFS host requirements (see [LFS Host Requirements](https://www.linuxfromscratch.org/lfs/view/stable/chapter02/hostreqs.html))

### Quick Start

```bash
# Clone and enter the project
cd pitayaos

# Run environment verification
./scripts/verify-environment.sh

# Follow the LFS build guide
cat docs/LFS_BUILD_GUIDE.md
```

## Development Methodology

Following professional OS engineering practices:

1. **Explain** - Document what will be developed
2. **Identify** - List involved files and components
3. **Assess** - Identify risks and dependencies
4. **Implement** - Write code/configuration
5. **Test** - Verify functionality
6. **Document** - Update documentation

## License

This project is licensed under the MIT License - see [LICENSE](LICENSE) for details.

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## References

- [Linux From Scratch Book](https://www.linuxfromscratch.org/lfs/)
- [Beyond Linux From Scratch](https://www.linuxfromscratch.org/blfs/)
- [LFS Packages](https://www.linuxfromscratch.org/lfs/downloads/packages/)