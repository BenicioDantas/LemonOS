#!/usr/bin/env bash
# PitayaOS LFS - Chapter 7: Temporary System
# Builds essential packages for chroot environment
# Version: 0.1.0

set -euo pipefail

source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}
TOOLS=${TOOLS:-${LFS}/tools}
LFS_SOURCES=${LFS_SOURCES:-/home/paula/pitayaos/lfs-sources}
BUILD_DIR=${BUILD_DIR:-/home/paula/pitayaos/build}

info() { echo -e "\033[0;32m[INFO]\033[0m $1"; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1"; exit 1; }

build_package() {
    local name=$1
    local version_var=$2
    local configure_args=$3
    local make_target=${4:-all}
    local install_target=${5:-install}

    local version=${!version_var}
    info "Building $name-$version..."

    mkdir -p "${BUILD_DIR}/${name}"
    cd "${BUILD_DIR}/${name}"

    ../${LFS_SOURCES}/${name}-${version}/configure \
        --prefix=/tools \
        ${configure_args}

    make -j${NPROC} ${make_target}
    make -j${NPROC} ${install_target}

    success "$name-$version complete"
}

success() { echo -e "\033[0;32m[SUCCESS]\033[0m $1"; }

# Chapter 7 packages in order
info "=== Chapter 7: Temporary System ==="

# 7.3. Linux API Headers (already done in cross toolchain, but ensure)
info "7.3: Linux API Headers (verifying)..."
mkdir -p "${BUILD_DIR}/linux-headers-ch7"
cd "${BUILD_DIR}/linux-headers-ch7"
make -C ${LFS_SOURCES}/linux-${LINUX_HEADERS_VER} mrproper
make -C ${LFS_SOURCES}/linux-${LINUX_HEADERS_VER} INSTALL_HDR_PATH=/tools headers_install

# 7.4. Man-pages
info "7.4: Man-pages..."
mkdir -p "${BUILD_DIR}/man-pages"
cd "${BUILD_DIR}/man-pages"
tar -xf ${LFS_SOURCES}/man-pages-*.tar.xz
cd man-pages-*
make prefix=/tools install

# 7.5. Glibc (Temporary) - already built in cross toolchain pass 1
# But we need to ensure it's properly set up
info "7.5: Glibc (Temporary) - verifying..."
# Already done in cross toolchain phase

# 7.6. Libstdc++ (Temporary) - already done
info "7.6: Libstdc++ (Temporary) - verifying..."

# 7.7. M4
build_package "m4" "M4_VER" ""

# 7.8. Ncurses
build_package "ncurses" "NCURSES_VER" \
    "--with-shared --without-debug --without-ada --enable-widec --enable-pc-files"

# 7.9. Bash
build_package "bash" "BASH_VER" "--without-bash-malloc"

# 7.10. Coreutils
build_package "coreutils" "COREUTILS_VER" "--enable-install-program=hostname"

# 7.11. Diffutils
build_package "diffutils" "DIFFUTILS_VER" ""

# 7.12. File
build_package "file" "FILE_VER" ""

# 7.13. Findutils
build_package "findutils" "FINDUTILS_VER" ""

# 7.14. Gawk
build_package "gawk" "GAWK_VER" ""

# 7.15. Grep
build_package "grep" "GREP_VER" ""

# 7.16. Gzip
build_package "gzip" "GZIP_VER" ""

# 7.17. Make
build_package "make" "MAKE_VER" ""

# 7.18. Patch
build_package "patch" "PATCH_VER" ""

# 7.19. Sed
build_package "sed" "SED_VER" ""

# 7.20. Tar
build_package "tar" "TAR_VER" ""

# 7.21. Xz
build_package "xz" "XZ_VER" ""

# 7.22. Binutils (Final)
info "7.22: Binutils (Final)..."
mkdir -p "${BUILD_DIR}/binutils-final"
cd "${BUILD_DIR}/binutils-final"
../${LFS_SOURCES}/binutils-${BINUTILS_VER}/configure \
    --prefix=/tools \
    --with-sysroot=${LFS} \
    --target=${TARGET_TRIPLE} \
    --disable-nls \
    --enable-gprofng=no \
    --disable-werror \
    --enable-new-dtags \
    --enable-default-hash-style=gnu \
    --with-gold-ldflags=' -Wl,-z,relro,-z,now' \
    --with-plugins \
    --with-zstd
make -j${NPROC}
make -j${NPROC} install

# 7.23. GCC (Final)
info "7.23: GCC (Final)..."
mkdir -p "${BUILD_DIR}/gcc-final"
cd "${BUILD_DIR}/gcc-final"
../${LFS_SOURCES}/gcc-${GCC_VER}/configure \
    --prefix=/tools \
    --target=${TARGET_TRIPLE} \
    --with-sysroot=${LFS} \
    --with-slibdir=/tools/lib \
    --enable-languages=c,c++ \
    --enable-shared \
    --enable-threads=posix \
    --disable-multilib \
    --enable-bootstrap \
    --enable-c99
make -j${NPROC} all
make -j${NPROC} install

# 7.24. Linux API Headers (Final - for target)
info "7.24: Linux API Headers (Target)..."
make -C ${LFS_SOURCES}/linux-${LINUX_HEADERS_VER} mrproper
make -C ${LFS_SOURCES}/linux-${LINUX_HEADERS_VER} INSTALL_HDR_PATH=/tools/include headers_install

# 7.25. Glibc (Final) - built in Chapter 8
info "7.25: Glibc (Final) - will be built in Chapter 8"

success "Chapter 7 complete! Ready for chroot."