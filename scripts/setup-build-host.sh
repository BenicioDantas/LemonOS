#!/usr/bin/env bash
# PitayaOS Build Host Setup - Optimized for Speed
# Instala dependências no Ubuntu/Debian com foco em performance
# Version: 0.1.0

set -euo pipefail

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}  PitayaOS Build Host Setup             ${NC}"
    echo -e "${BLUE}  Otimizado para Máximo Desempenho     ${NC}"
    echo -e "${BLUE}========================================${NC}"
    echo
}

info() { echo -e "${GREEN}[INFO]${NC} $1"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    error "Este script deve ser executado como root (ou via sudo)"
    exit 1
fi

# Update package lists FIRST (critical for speed)
info "Atualizando listas de pacotes (apt update)..."
apt update -qq 2>/dev/null
success "Listas atualizadas"

# Essential build packages (minimal set for LFS)
PACKAGES=(
    # Compiler toolchain
    build-essential                      # gcc, make, dpkg-checkarchitecture, etc.
    bison                                # Parser generator
    flex                                 # Lexical analyzer
    libncurses-dev                       # For readline, etc.

    # Download and verification
    wget                                 # Download sources
    curl                                 # Alternative download
    gnupg                                # GPG verification
    sha256sum                            # Already in coreutils, but explicit
    textutils                            # For various utilities

    # Filesystem and storage
    libelf-dev                           # For kernel, tools
    libssl-dev                           # For HTTPS, verification
    bc                                   # Calculator, used in build
    libmpc-dev                           # For GCC decimal floats
    libgmp-dev                           # For GCC
    libgcrypt-dev                        # For crypto operations

    # Text processing
    libxml2-dev                          # For some packages
    libcurl4-openssl-dev                 # For curl support

    # Unit conversion and math
    libzstd-dev                          # zstd support
    liblz4-dev                           # lz4 support
    libxz-dev                            # xz support
    libzlib-dev                          # zlib support
)

info "Instalando pacotes essenciais para LFS (${#PACKAGES[@]} pacotes)..."
apt install -y -qq "${PACKAGES[@]}" 2>&1 | tail -5

# Configure MAKEFLAGS for maximum parallelism
info "Configurando MAKEFLAGS para máximo paralelismo..."
NPROC=$(nproc)
echo "MAKEFLAGS=\"-j${NPROC}\"" > /etc/profile.d/makeflags.sh
echo "NINJAFLAGS=\"-j${NPROC}\"" >> /etc/profile.d/makeflags.sh
chmod +x /etc/profile.d/makeflags.sh
success "MAKEFLAGS configurado para -j${NPROC}"

# Set compiler flags for performance
info "Configurando flags do compilador otimizadas..."
cat > /etc/profile.d/pitayaos-compiler-flags.sh << 'EOF'
# PitayaOS Compiler Flags - Optimized for Speed
# These flags are applied when building PitayaOS

# Native optimization for the build host CPU
export CFLAGS="-O3 -march=native -pipe -fomit-frame-pointer -funroll-loops"
export CXXFLAGS="${CFLAGS}"
export LDFLAGS="-Wl,-O2 -Wl,--as-needed -Wl,-z,relro -Wl,-z,now"

# Enable LTO (Link Time Optimization) for final binary speed
export LTO_EXEC_WRAPPER=/usr/bin/true
EOF
chmod +x /etc/profile.d/pitayaos-compiler-flags.sh
success "Flags do compilador configuradas (-O3, -march=native)"

# Configure tmpfs for build tmp space (if enough RAM)
TOTAL_RAM_GB=$(free -g | awk '/Mem:/ {print $2}')
if [[ ${TOTAL_RAM_G:-0} -ge 8 ]]; then
    info "Sistema tem ${TOTAL_RAM_G}GB RAM - configurando tmpfs para builds..."
    mkdir -p /tmp/pitayaos-build
    mount -t tmpfs -o size=4G tmpfs /tmp/pitayaos-build 2>/dev/null && success "tmpfs configurado em /tmp/pitayaos-build" || warn "Não foi possível montar tmpfs"
fi

# Set up ccache if available (speeds up recompilation)
if command -v ccache &>/dev/null; then
    info "ccache encontrado - configurando para builds LFS..."
    CCACHE_DIR=/opt/ccache/pitayaos
    mkdir -p "$CCACHE_DIR"
    chmod 777 "$CCACHE_DIR"
    export CCACHE_DIR
    # Cache size: 5GB should be plenty for LFS
    ccache -M 5G 2>/dev/null
    success "ccache configurado em ${CCACHE_DIR}"
else
    warn "ccache não encontrado - instalaria com: apt install -y ccache"
fi

# Create build directories
info "Criando diretórios de build..."
mkdir -p /mnt/lfs
mkdir -p /mnt/lfs/tools
mkdir -p /mnt/lfs/source
mkdir -p /mnt/lfs/build
mkdir -p /home/paula/pitayaos/build
mkdir -p /home/paula/pitayaos/lfs-sources
success "Diretórios de build criados"

# Final verification
info "Verificando ambiente de build..."
command -v gcc && gcc --version | head -1 && success "GCC disponível"
command -v make && make --version | head -1 && success "Make disponível"
command -wget && success "Wget disponível"

echo
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}  Setup do Host de Build Concluído!     ${NC}"
echo -e "${BLUE}========================================${NC}"
echo
info "Próximos passos:"
echo "  1. Reinicialize o terminal ou rode: source /etc/profile.d/makeflags.sh"
echo "  2. source /etc/profile.d/pitayaos-compiler-flags.sh"
echo "  3. Entre na VM e clonado o repo: git clone .../pitayaos.git"
echo "  4. Rode: ./scripts/verify-environment.sh"
echo "  5. Rode: ./scripts/download-sources.sh"
echo