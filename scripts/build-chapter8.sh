#!/usr/bin/env bash
# PitayaOS LFS - Chapter 8: Final LFS System
# Builds all packages for the final system inside chroot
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
success() { echo -e "\033[0;32m[SUCCESS]\033[0m $1"; }

# Helper to build packages in chroot
build_chroot() {
    local script=$1
    info "Running in chroot: $script"
    chroot "${LFS}" /usr/bin/env -i \
        HOME=/root \
        TERM="${TERM}" \
        PS1='(lfs chroot) \u:\w\$ ' \
        PATH=/usr/bin:/usr/sbin:/bin:/sbin \
        MAKEFLAGS="-j${NPROC}" \
        NPROC="${NPROC}" \
        CFLAGS="-O3 -pipe -march=x86-64-v3 -mtune=generic -fstack-protector-strong -fstack-clash-protection -fcf-protection=full -D_FORTIFY_SOURCE=3" \
        CXXFLAGS="-O3 -pipe -march=x86-64-v3 -mtune=generic -fstack-protector-strong -fstack-clash-protection -fcf-protection=full -D_FORTIFY_SOURCE=3" \
        LDFLAGS="-Wl,-z,relro,-z,now,-z,pack-relative-relocs -Wl,--as-needed -Wl,-z,noexecstack" \
        /bin/bash --login -c "cd /sources && bash ${script}"
}

# Build individual package function
build_pkg() {
    local name=$1
    local version_var=$2
    local configure_args=$3
    local make_target=${4:-all}
    local install_target=${5:-install}

    local version=${!version_var}
    info "Building $name-$version..."

    mkdir -p "/tmp/build/${name}"
    cd "/tmp/build/${name}"

    /sources/${name}-${version}/configure \
        --prefix=/usr \
        ${configure_args}

    make -j${NPROC} ${make_target}
    make -j${NPROC} ${install_target}

    # Clean up
    cd /
    rm -rf "/tmp/build/${name}"

    success "$name-$version complete"
}

# We'll generate a chroot script that builds everything
info "=== Chapter 8: Final LFS System ==="

# First, create the chroot build script
cat > "${LFS}/sources/build-chroot.sh" << 'CHROOT_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail

source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

info() { echo -e "\033[0;32m[INFO]\033[0m $1"; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1"; exit 1; }
success() { echo -e "\033[0;32m[SUCCESS]\033[0m $1"; }

NPROC=$(nproc)
export MAKEFLAGS="-j${NPROC}"

cd /sources

# 8.3. Man-pages
info "8.3: Man-pages..."
tar -xf man-pages-*.tar.xz
cd man-pages-*
make prefix=/usr install
cd /sources && rm -rf man-pages-*

# 8.4. Iana-etc
info "8.4: Iana-etc..."
tar -xf iana-etc-*.tar.gz
cd iana-etc-*
make
make install
cd /sources && rm -rf iana-etc-*

# 8.5. Glibc (Final)
info "8.5: Glibc (Final)..."
tar -xf glibc-*.tar.xz
cd glibc-*
mkdir -v build
cd build
../configure \
    --prefix=/usr \
    --enable-kernel=5.10 \
    --enable-add-ons \
    --enable-cet=yes \
    --with-headers=/usr/include \
    --disable-nls \
    --disable-profile \
    --enable-bind-strong \
    --with-binutils-ver=${BINUTILS_VER} \
    --with-gcc-version=${GCC_VER}
make -j${NPROC}
make -j${NPROC} install
# Fix for /usr/lib/libc.so
sed -i '/rtld/s@/lib@/usr/lib@' /usr/bin/ldd
cd /sources && rm -rf glibc-*

# 8.6. Zlib
info "8.6: Zlib..."
tar -xf zlib-*.tar.xz
cd zlib-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf zlib-*

# 8.7. Bzip2
info "8.7: Bzip2..."
tar -xf bzip2-*.tar.gz
cd bzip2-*
make -j${NPROC}
make PREFIX=/usr install
cd /sources && rm -rf bzip2-*

# 8.8. Xz
info "8.8: Xz..."
tar -xf xz-*.tar.xz
cd xz-*
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/xz-${XZ_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf xz-*

# 8.9. Zstd
info "8.9: Zstd..."
tar -xf zstd-*.tar.gz
cd zstd-*
make -j${NPROC} prefix=/usr
make -j${NPROC} prefix=/usr install
rm -v /usr/lib/libzstd.a
cd /sources && rm -rf zstd-*

# 8.10. File
info "8.10: File..."
tar -xf file-*.tar.gz
cd file-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf file-*

# 8.11. Readline
info "8.11: Readline..."
tar -xf readline-*.tar.gz
cd readline-*
sed -i '/MV.*old/d' Makefile.in
sed -i '/{OLDSUFF}/c:' support/shlib-install
./configure --prefix=/usr --disable-static --with-curses
make -j${NPROC} SHLIB_LIBS="-lncursesw"
make -j${NPROC} SHLIB_LIBS="-lncursesw" install
cd /sources && rm -rf readline-*

# 8.12. M4
info "8.12: M4..."
tar -xf m4-*.tar.xz
cd m4-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf m4-*

# 8.13. Bc
info "8.13: Bc..."
tar -xf bc-*.tar.xz
cd bc-*
./configure --prefix=/usr -G -O3 -r
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf bc-*

# 8.14. Flex
info "8.14: Flex..."
tar -xf flex-*.tar.gz
cd flex-*
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/flex-${FLEX_VER}
make -j${NPROC}
make -j${NPROC} install
ln -sv flex /usr/bin/lex
cd /sources && rm -rf flex-*

# 8.15. Tcl
info "8.15: Tcl..."
tar -xf tcl-*.tar.gz
cd tcl*/unix
./configure --prefix=/usr --mandir=/usr/share/man
make -j${NPROC}
make -j${NPROC} install
chmod -v u+w /usr/lib/libtcl*.so
make -j${NPROC} install-private-headers
ln -sfv tclsh8.6 /usr/bin/tclsh
cd /sources && rm -rf tcl*/

# 8.16. Expect
info "8.16: Expect..."
tar -xf expect-*.tar.gz
cd expect-*/
./configure --prefix=/usr --with-tcl=/usr/lib --enable-shared --disable-static
make -j${NPROC}
make -j${NPROC} install
ln -sfv expect5.45.4 /usr/bin/expect
cd /sources && rm -rf expect*/

# 8.17. DejaGNU
info "8.17: DejaGNU..."
tar -xf dejagnu-*.tar.gz
cd dejagnu-*
./configure --prefix=/usr
make -j${NPROC} install
cd /sources && rm -rf dejagnu-*

# 8.18. Pkgconf
info "8.18: Pkgconf..."
tar -xf pkgconf-*.tar.xz
cd pkgconf-*
./configure --prefix=/usr --disable-static --with-pc-path=/usr/lib/pkgconfig:/usr/share/pkgconfig
make -j${NPROC}
make -j${NPROC} install
ln -sfv pkgconf /usr/bin/pkg-config
cd /sources && rm -rf pkgconf-*

# 8.19. Ncurses
info "8.19: Ncurses..."
tar -xf ncurses-*.tar.gz
cd ncurses-*
./configure --prefix=/usr --mandir=/usr/share/man --with-shared --without-debug --without-normal --with-cxx-shared --enable-pc-files --enable-widec --with-pkg-config-libdir=/usr/lib/pkgconfig
make -j${NPROC}
make -j${NPROC} install
for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc /usr/lib/pkgconfig/${lib}.pc
done
ln -sfv libncursesw.so /usr/lib/libcurses.so
cd /sources && rm -rf ncurses-*

# 8.20. Sed
info "8.20: Sed..."
tar -xf sed-*.tar.xz
cd sed-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf sed-*

# 8.21. Psmisc
info "8.21: Psmisc..."
tar -xf psmisc-*.tar.xz
cd psmisc-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf psmisc-*

# 8.22. Gettext
info "8.22: Gettext..."
tar -xf gettext-*.tar.xz
cd gettext-*
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/gettext-${GETTEXT_VER}
make -j${NPROC}
make -j${NPROC} install
chmod -v 0755 /usr/lib/preloadable_libintl.so
cd /sources && rm -rf gettext-*

# 8.23. Bison
info "8.23: Bison..."
tar -xf bison-*.tar.xz
cd bison-*
./configure --prefix=/usr --docdir=/usr/share/doc/bison-${BISON_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf bison-*

# 8.24. Grep
info "8.24: Grep..."
tar -xf grep-*.tar.xz
cd grep-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf grep-*

# 8.25. Bash
info "8.25: Bash..."
tar -xf bash-*.tar.gz
cd bash-*
./configure --prefix=/usr --with-bash-malloc=no --docdir=/usr/share/doc/bash-${BASH_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf bash-*

# 8.26. Libtool
info "8.26: Libtool..."
tar -xf libtool-*.tar.xz
cd libtool-*
./configure --prefix=/usr --disable-static
make -j${NPROC}
make -j${NPROC} install
rm -fv /usr/lib/libltdl.a
cd /sources && rm -rf libtool-*

# 8.27. GDBM
info "8.27: GDBM..."
tar -xf gdbm-*.tar.gz
cd gdbm-*
./configure --prefix=/usr --disable-static --enable-libgdbm-compat
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf gdbm-*

# 8.28. Gperf
info "8.28: Gperf..."
tar -xf gperf-*.tar.gz
cd gperf-*
./configure --prefix=/usr --docdir=/usr/share/doc/gperf-${GPERF_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf gperf-*

# 8.29. Expat
info "8.29: Expat..."
tar -xf expat-*.tar.xz
cd expat-*
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/expat-${EXPAT_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf expat-*

# 8.30. Inetutils
info "8.30: Inetutils..."
tar -xf inetutils-*.tar.xz
cd inetutils-*
./configure --prefix=/usr --bindir=/usr/bin --localstatedir=/var --disable-logger --disable-whois --disable-rcp --disable-rexec --disable-rlogin --disable-rsh --disable-servers
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf inetutils-*

# 8.31. Less
info "8.31: Less..."
tar -xf less-*.tar.gz
cd less-*
./configure --prefix=/usr --sysconfdir=/etc
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf less-*

# 8.32. Perl
info "8.32: Perl..."
tar -xf perl-*.tar.xz
cd perl-*
export BUILD_ZLIB=False
export BUILD_BZIP2=0
sh Configure -des -Dprefix=/usr -Dvendorprefix=/usr -Dprivlib=/usr/lib/perl5/5.38/core_perl -Darchlib=/usr/lib/perl5/5.38/core_perl -Dsitelib=/usr/lib/perl5/5.38/site_perl -Dsitearch=/usr/lib/perl5/5.38/site_perl -Dvendorlib=/usr/lib/perl5/5.38/vendor_perl -Dvendorarch=/usr/lib/perl5/5.38/vendor_perl -Dman1dir=/usr/share/man/man1 -Dman3dir=/usr/share/man/man3 -Dpager="/usr/bin/less -isR" -Duseshrplib -Dusethreads
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf perl-*

# 8.33. XML::Parser
info "8.33: XML::Parser..."
tar -xf XML-Parser-*.tar.gz
cd XML-Parser-*
perl Makefile.PL
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf XML-Parser-*

# 8.34. Intltool
info "8.34: Intltool..."
tar -xf intltool-*.tar.gz
cd intltool-*
./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/intltool-${INTLTOOL_VER}
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf intltool-*

# 8.35. Autoconf
info "8.35: Autoconf..."
tar -xf autoconf-*.tar.xz
cd autoconf-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf autoconf-*

# 8.36. Automake
info "8.36: Automake..."
tar -xf automake-*.tar.xz
cd automake-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf automake-*

# 8.37. Kmod
info "8.37: Kmod..."
tar -xf kmod-*.tar.xz
cd kmod-*
./configure --prefix=/usr --sysconfdir=/etc --with-openssl --with-zlib --with-zstd --with-xz
make -j${NPROC}
make -j${NPROC} install
for target in depmod insmod modinfo modprobe rmmod; do
    ln -sfv ../bin/kmod /usr/sbin/${target}
done
ln -sfv kmod /usr/bin/lsmod
cd /sources && rm -rf kmod-*

# 8.38. Libelf
info "8.38: Libelf..."
tar -xf elfutils-*.tar.bz2
cd elfutils-*
./configure --prefix=/usr --disable-debuginfod --enable-libdebuginfod=dummy
make -j${NPROC}
make -j${NPROC} install
rm -fv /usr/lib/libelf.a
cd /sources && rm -rf elfutils-*

# 8.39. Libffi
info "8.39: Libffi..."
tar -xf libffi-*.tar.gz
cd libffi-*
./configure --prefix=/usr --disable-static --with-gcc-arch=native
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf libffi-*

# 8.40. OpenSSL
info "8.40: OpenSSL..."
tar -xf openssl-*.tar.gz
cd openssl-*
./config --prefix=/usr --openssldir=/etc/ssl --libdir=lib shared zlib-dynamic
make -j${NPROC}
make -j${NPROC} install
sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
cd /sources && rm -rf openssl-*

# 8.41. Python
info "8.41: Python..."
tar -xf Python-*.tar.xz
cd Python-*
./configure --prefix=/usr --enable-shared --with-system-expat --with-system-ffi --enable-optimizations
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf Python-*

# 8.42. Flit
info "8.42: Flit..."
tar -xf flit-*.tar.gz
cd flit-*
pip3 install --no-index --no-build-isolation --no-deps .
cd /sources && rm -rf flit-*

# 8.43. Wheel
info "8.43: Wheel..."
tar -xf wheel-*.tar.gz
cd wheel-*
pip3 install --no-index --no-build-isolation --no-deps .
cd /sources && rm -rf wheel-*

# 8.44. Setuptools
info "8.44: Setuptools..."
tar -xf setuptools-*.tar.gz
cd setuptools-*
pip3 install --no-index --no-build-isolation --no-deps .
cd /sources && rm -rf setuptools-*

# 8.45. Ninja
info "8.45: Ninja..."
tar -xf ninja-*.tar.gz
cd ninja-*
export NINJAJOBS="${NPROC}"
python3 configure.py --bootstrap
install -vm755 ninja /usr/bin/
install -vDm644 misc/bash-completion /usr/share/bash-completion/completions/ninja
install -vDm644 misc/zsh-completion /usr/share/zsh/site-functions/_ninja
cd /sources && rm -rf ninja-*

# 8.46. Meson
info "8.46: Meson..."
tar -xf meson-*.tar.gz
cd meson-*
pip3 install --no-index --no-build-isolation --no-deps .
cd /sources && rm -rf meson-*

# 8.47. Coreutils
info "8.47: Coreutils..."
tar -xf coreutils-*.tar.xz
cd coreutils-*
./configure --prefix=/usr --enable-no-install-program=kill,uptime
make -j${NPROC}
make -j${NPROC} install
mv -v /usr/bin/chroot /usr/sbin
cd /sources && rm -rf coreutils-*

# 8.48. Diffutils
info "8.48: Diffutils..."
tar -xf diffutils-*.tar.xz
cd diffutils-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf diffutils-*

# 8.49. Gawk
info "8.49: Gawk..."
tar -xf gawk-*.tar.xz
cd gawk-*
sed -i 's/extras//' Makefile.in
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf gawk-*

# 8.50. Findutils
info "8.50: Findutils..."
tar -xf findutils-*.tar.xz
cd findutils-*
./configure --prefix=/usr --localstatedir=/var/lib/locate
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf findutils-*

# 8.51. Groff
info "8.51: Groff..."
tar -xf groff-*.tar.gz
cd groff-*
PAGE=A4 ./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf groff-*

# 8.52. GRUB (from our build-grub.sh)
info "8.52: GRUB..."
tar -xf grub-*.tar.xz
cd grub-*
./configure --prefix=/usr --sysconfdir=/etc --disable-efiemu --disable-werror --with-platform=efi --target=x86_64-efi
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf grub-*

# 8.53. Gzip
info "8.53: Gzip..."
tar -xf gzip-*.tar.xz
cd gzip-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf gzip-*

# 8.54. IPRoute2
info "8.54: IPRoute2..."
tar -xf iproute2-*.tar.xz
cd iproute2-*
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf iproute2-*

# 8.55. Kbd
info "8.55: Kbd..."
tar -xf kbd-*.tar.xz
cd kbd-*
./configure --prefix=/usr --disable-vlock
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf kbd-*

# 8.56. Libpipeline
info "8.56: Libpipeline..."
tar -xf libpipeline-*.tar.gz
cd libpipeline-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf libpipeline-*

# 8.57. Make
info "8.57: Make..."
tar -xf make-*.tar.gz
cd make-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf make-*

# 8.58. Patch
info "8.58: Patch..."
tar -xf patch-*.tar.xz
cd patch-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf patch-*

# 8.59. Tar
info "8.59: Tar..."
tar -xf tar-*.tar.xz
cd tar-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf tar-*

# 8.60. Texinfo
info "8.60: Texinfo..."
tar -xf texinfo-*.tar.xz
cd texinfo-*
./configure --prefix=/usr
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf texinfo-*

# 8.61. Vim
info "8.61: Vim..."
tar -xf vim-*.tar.gz
cd vim-*
./configure --prefix=/usr --with-tlib=ncursesw
make -j${NPROC}
make -j${NPROC} install
ln -sfv vim /usr/bin/vi
for n in /usr/share/man/{,*/}man1/vim.1; do
    ln -sfv vim.1 ${n%/*}/vi.1
done
cd /sources && rm -rf vim-*

# 8.62. Udev (part of systemd, but we'll handle separately)
info "8.62: Systemd (see separate build)..."

# 8.63. Man-DB
info "8.63: Man-DB..."
tar -xf man-db-*.tar.xz
cd man-db-*
./configure --prefix=/usr --disable-setuid --enable-cache-owner=bin --with-browser=/usr/bin/lynx --with-vgrind=/usr/bin/vgrind --with-grap=/usr/bin/grap
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf man-db-*

# 8.64. Procps
info "8.64: Procps..."
tar -xf procps-ng-*.tar.xz
cd procps-ng-*
./configure --prefix=/usr --disable-static --disable-kill --with-systemd
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf procps-ng-*

# 8.65. Util-linux
info "8.65: Util-linux..."
tar -xf util-linux-*.tar.xz
cd util-linux-*
./configure --prefix=/usr --bindir=/usr/bin --libdir=/usr/lib --runstatedir=/run --enable-write --enable-chfn-chsh --disable-login --disable-su --disable-setpriv --disable-runuser --disable-pylibmount --disable-liblastlog2 --disable-static --without-python
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf util-linux-*

# 8.66. E2fsprogs
info "8.66: E2fsprogs..."
tar -xf e2fsprogs-*.tar.xz
cd e2fsprogs-*
mkdir -v build
cd build
../configure --prefix=/usr --sysconfdir=/etc --enable-elf-shlibs --disable-libblkid --disable-libuuid --disable-uuidd --disable-fsck
make -j${NPROC}
make -j${NPROC} install
rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss,libuuid}.a
cd /sources && rm -rf e2fsprogs-*

# 8.67. Sysklogd
info "8.67: Sysklogd..."
tar -xf sysklogd-*.tar.gz
cd sysklogd-*
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf sysklogd-*

# 8.68. Sysvinit
info "8.68: Sysvinit..."
tar -xf sysvinit-*.tar.xz
cd sysvinit-*
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf sysvinit-*

# 8.69. Udev-lfs (config)
info "8.69: Udev-lfs config..."

# 8.70. Network setup
info "8.70: Network setup..."

# 8.71. Shadow
info "8.71: Shadow..."
tar -xf shadow-*.tar.xz
cd shadow-*
sed -i 's/groups$(EXEEXT) //' src/Makefile.in
find man -name Makefile.in -exec sed -i 's/groups\.1 / /' {} \;
sed -i 's/enforce_for_root//' src/pam.c
./configure --prefix=/usr --sysconfdir=/etc --disable-static --with-group-name-max-length=32 --with-yescrypt
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf shadow-*

# 8.72. Libcap
info "8.72: Libcap..."
tar -xf libcap-*.tar.xz
cd libcap-*
sed -i '/install -m.*STA/d' libcap/Makefile
make -j${NPROC} prefix=/usr lib=lib
make -j${NPROC} prefix=/usr lib=lib install
chmod -v 755 /usr/lib/libcap.so
cd /sources && rm -rf libcap-*

# 8.73. Libxcrypt
info "8.73: Libxcrypt..."
tar -xf libxcrypt-*.tar.xz
cd libxcrypt-*
./configure --prefix=/usr --enable-hashes=strong --enable-obsolete-api=no --disable-static --disable-failure-tokens
make -j${NPROC}
make -j${NPROC} install
cd /sources && rm -rf libxcrypt-*

# 8.74. Binutils (Final)
info "8.74: Binutils (Final)..."
tar -xf binutils-*.tar.xz
cd binutils-*
mkdir -v build
cd build
../configure --prefix=/usr --sysconfdir=/etc --enable-gold --enable-ld=default --enable-plugins --enable-shared --disable-werror --enable-64-bit-bfd --with-system-zlib --enable-default-hash-style=gnu
make -j${NPROC} tooldir=/usr
make -j${NPROC} tooldir=/usr install
rm -fv /usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.a
cd /sources && rm -rf binutils-*

# 8.75. GCC (Final)
info "8.75: GCC (Final)..."
tar -xf gcc-*.tar.xz
cd gcc-*
mkdir -v build
cd build
../configure --prefix=/usr --disable-multilib --enable-languages=c,c++,fortran --with-system-zlib --enable-default-pie --enable-default-ssp --enable-host-shared --disable-libssp --disable-libvtv --disable-libquadmath --enable-linker-build-id --with-build-config=bootstrap-lto --enable-lto
make -j${NPROC}
make -j${NPROC} install
ln -sfv gcc /usr/bin/cc
cd /sources && rm -rf gcc-*

# 8.76. Kernel (from our build-kernel.sh)
info "8.76: Kernel (see separate build)..."

# 8.77. Clean up
info "8.77: Cleaning up..."
rm -rf /tmp/*
find /usr/lib /usr/libexec -name \*.la -delete
find /usr -depth -name \*.a -delete 2>/dev/null || true

success "Chapter 8 complete! Final LFS system built."

CHROOT_SCRIPT

chmod +x "${LFS}/sources/build-chroot.sh"

info "Chapter 8 chroot script created at ${LFS}/sources/build-chroot.sh"
info "To run: chroot ${LFS} /sources/build-chroot.sh"

success "Chapter 8 script ready"