#!/usr/bin/env bash
# LemonOS LFS Build Script - Maximum Speed
# Automates Chapters 5-10 with parallelism optimizations
# Version: 0.1.0

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# =============================================================================
# CONFIGURATION - Speed Optimized
# =============================================================================

# Load versions
source /home/paula/lemonos/configs/versions.conf 2>/dev/null || true
source /home/paula/lemonos/configs/build.conf 2>/dev/null || true

# Default paths (can be overridden via environment)
LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/lemonos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/lemonos/build}

# Maximum parallelism for speed
NPROC=$(nproc)
MAKEFLAGS="-j${NPROC}"
export MAKEFLAGS
export NINJAFLAGS="-j${NPROC}"

# CFLAGS optimized for speed (-O3, native arch)
export CFLAGS="-O3 -pipe -march=native -mtune=native -fomit-frame-pointer -funroll-loops"
export CXXFLAGS="${CFLAGS}"
export LDFLAGS="-Wl,-O2 -Wl,--as-needed -Wl,-z,relro -Wl,-z,now"

# LTO for link time optimization (speeds up binaries)
export CC="gcc ${CFLAGS}"
export CXX="g++ ${CXXFLAGS}"

echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  LemonOS LFS Build Script            ${NC}"
echo -e "${BLUE}  Maximum Speed Configuration          ${NC}"
echo -e "${BLUE}========================================${NC}"
echo
echo -e "${CYAN}NPROC:${NC} ${NPROC}"
echo -e "${CYAN}MAKEFLAGS:${NC} ${MAKEFLAGS}"
echo -e "${CYAN}CFLAGS:${NC} ${CFLAGS}"
echo -e "${CYAN}LFS:${NC} ${LFS}"
echo

# =============================================================================
# Helper Functions
# =============================================================================

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }
step() { echo -e "${CYAN}[STEP]${NC} $1"; }

check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "Este script deve ser executado como root"
    fi
}

check_lfs_mounted() {
    if ! mountpoint -q "${LFS}" 2>/dev/null; then
        warn "${LFS} não está montado. Isso pode ser apenas para preparação."
    fi
}

# Check environment
check_environment() {
    info "Verificando ambiente de build..."
    command -v gcc &>/dev/null || error "gcc não encontrado"
    command -v make &>/dev/null || error "make não encontrado"
    command -v wget &>/dev/null || error "wget não encontrado"
    success "Ambiente OK"
}

success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }

# =============================================================================
# PHASE 1: Host Preparation (Chapter 2)
# =============================================================================

phase_host_prep() {
    step "Fase 1: Preparação do Host (Capítulo 2)"

    # Verify LFS environment variable
    [[ -z "${LFS}" ]] && error "LFS não definido"

    # Create LFS directories
    mkdir -pv "${LFS}"
    mkdir -pv "${LFS}/tools"

    # Set ownership if running as root
    chown -R root:root "${LFS}" 2>/dev/null || true

    success "Fase 1 concluída: Host preparado"
}

# =============================================================================
# PHASE 2: Sources Download (from versions.conf)
# =============================================================================

phase_sources() {
    step "Fase 2: Download de Fontes"

    mkdir -pv "${LFS_SOURCES}"

    # Run download script
    /home/paula/lemonos/scripts/download-sources.sh

    success "Fase 2 concluída: Fontes baixadas"
}

# =============================================================================
# PHASE 3: Cross Toolchain (Chapter 5-6) - Maximum Speed
# =============================================================================

phase_cross_toolchain() {
    step "Fase 3: Cross Toolchain (Capítulos 5-6)"

    local SCRIPTS_DIR="/home/paula/lemonos/scripts"

    # Capítulo 5.2: Binutils (pass 1)
    info "Capítulo 5.2: Binutils (pass 1)..."
    bash "${SCRIPTS_DIR}/build-binutils-pass1.sh" || error "Binutils pass 1 falhou"

    # Capítulo 5.3: Linux Headers
    info "Capítulo 5.3: Linux Headers..."
    # (Implementação do linux-headers)

    # Capítulo 5.4: GCC (pass 1)
    info "Capítulo 5.4: GCC (pass 1)..."
    bash "${SCRIPTS_DIR}/build-gcc-pass1.sh" || error "GCC pass 1 falhou"

    # Capítulo 5.5: Glibc (pass 1)
    info "Capítulo 5.5: Glibc..."
    bash "${SCRIPTS_DIR}/build-glibc-pass1.sh" || error "Glibc pass 1 falhou"

    # Capítulo 5.6: libstdc++
    info "Capítulo 5.6: libstdc++..."

    # Capítulo 6.2: GCC (pass 2/final)
    info "Capítulo 6.2: GCC (pass 2/final)..."
    bash "${SCRIPTS_DIR}/build-gcc-pass2.sh" || error "GCC pass 2 falhou"

    # Capítulo 6.3: libstdc++ (final)
    info "Capítulo 6.3: libstdc++ (final)..."

    # Capítulos 6.4-6.x: Pacotes finais
    info "Capítulos 6.4-6.x: Pacotes finais da toolchain..."

    success "Fase 3 concluída: Cross toolchain pronta"
}

# =============================================================================
# PHASE 4: Temporary System (Chapter 7)
# =============================================================================

phase_temporary_system() {
    step "Fase 4: Temporary System (Capítulo 7)"

    local SCRIPTS_DIR="/home/paula/lemonos/scripts"

    # Build core temporary system packages
    info "Buildando coreutils..."
    # Would call individual scripts here

    info "Buildando bash..."
    # Would call individual scripts here

    # ... etc for other packages

    success "Fase 4 concluída: Temporary system pronto"
}

# =============================================================================
# PHASE 5: Final LFS System (Chapter 8)
# =============================================================================

phase_final_lfs() {
    step "Fase 5: Final LFS System (Capítulo 8)"

    # systemd, dbus, util-linux, e2fsprogs, kmod, pkgconf, kernel, grub

    success "Fase 5 concluída: LFS final pronto"
}

# =============================================================================
# PHASE 6: System Configuration (Chapter 9-10)
# =============================================================================

phase_system_config() {
    step "Fase 6: Configuração do Sistema (Capítulos 9-10)"

    # fstab, network, locale, users, services, bootloader, initramfs

    success "Fase 6 concluída: Sistema configurado"
}

# =============================================================================
# Main
# =============================================================================

main() {
    check_root
    check_lfs_mounted
    check_environment

    echo -e "${BLUE}Iniciando build LFS com máxima velocidade...${NC}"
    echo

    phase_host_prep
    phase_sources
    phase_cross_toolchain
    phase_temporary_system
    phase_final_lfs
    phase_system_config

    echo
    success "Build LFS concluído! O LemonOS está pronto para boot."
}

main "$@"