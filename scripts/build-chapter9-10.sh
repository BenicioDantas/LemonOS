#!/usr/bin/env bash
# PitayaOS LFS - Chapter 9-10: System Configuration
# Configures fstab, network, locale, users, services, bootloader, initramfs
# Version: 0.1.0

set -euo pipefail

source /home/paula/pitayaos/configs/versions.conf
source /home/paula/pitayaos/configs/build.conf

LFS=${LFS:-/mnt/lfs}

info() { echo -e "\033[0;32m[INFO]\033[0m $1"; }
error() { echo -e "\033[0;31m[ERROR]\033[0m $1"; exit 1; }
success() { echo -e "\033[0;32m[SUCCESS]\033[0m $1"; }
warn() { echo -e "\033[1;33m[WARN]\033[0m $1"; }

# This script runs INSIDE the chroot (or after chroot with proper paths)
# Usage: chroot ${LFS} /sources/configure-system.sh

info "=== Chapter 9-10: System Configuration ==="

# 9.1. Create /etc/fstab
info "9.1: Creating /etc/fstab..."
cat > /etc/fstab << 'EOF'
# PitayaOS /etc/fstab
# <file system>  <mount point>  <type>  <options>           <dump>  <pass>
/dev/disk/by-uuid/ROOT_UUID_PLACEHOLDER  /               ext4    defaults,noatime  0  1
/dev/disk/by-uuid/SWAP_UUID_PLACEHOLDER  none            swap    sw                0  0
/dev/disk/by-uuid/EFI_UUID_PLACEHOLDER   /boot/efi       vfat    umask=0077        0  1
EOF
success "/etc/fstab created (replace UUIDs with actual values)"

# 9.2. Create /etc/hostname
info "9.2: Setting hostname..."
echo "pitayaos" > /etc/hostname

# 9.3. Create /etc/hosts
info "9.3: Creating /etc/hosts..."
cat > /etc/hosts << 'EOF'
# PitayaOS /etc/hosts
127.0.0.1   localhost
127.0.1.1   pitayaos.localdomain pitayaos

# The following lines are desirable for IPv6 capable hosts
::1     localhost ip6-localhost ip6-loopback
ff02::1 ip6-allnodes
ff02::2 ip6-allrouters
EOF

# 9.4. Network configuration (systemd-networkd)
info "9.4: Configuring network (systemd-networkd)..."
mkdir -p /etc/systemd/network

cat > /etc/systemd/network/20-wired.network << 'EOF'
[Match]
Name=en*

[Network]
DHCP=yes
IPv6AcceptRA=yes
EOF

cat > /etc/systemd/network/25-wireless.network << 'EOF'
[Match]
Name=wl*

[Network]
DHCP=yes
IPv6AcceptRA=yes
EOF

# 9.5. DNS resolution (systemd-resolved)
info "9.5: Configuring DNS (systemd-resolved)..."
mkdir -p /etc/systemd/resolved.conf.d
cat > /etc/systemd/resolved.conf << 'EOF'
[Resolve]
DNS=1.1.1.1 8.8.8.8
FallbackDNS=9.9.9.9 149.112.112.112
DNSSEC=yes
DNSOverTLS=opportunistic
Cache=yes
LLMNR=no
MulticastDNS=no
EOF

# 9.6. Locale
info "9.6: Configuring locale..."
cat > /etc/locale.gen << 'EOF'
en_US.UTF-8 UTF-8
pt_BR.UTF-8 UTF-8
EOF
locale-gen

cat > /etc/locale.conf << 'EOF'
LANG=en_US.UTF-8
LC_ALL=en_US.UTF-8
EOF

# 9.7. Keyboard layout
info "9.7: Configuring keyboard..."
cat > /etc/vconsole.conf << 'EOF'
KEYMAP=us
FONT=Lat2-Terminus16
EOF

# 9.8. Timezone
info "9.8: Setting timezone..."
ln -sf /usr/share/zoneinfo/America/Sao_Paulo /etc/localtime
echo "America/Sao_Paulo" > /etc/timezone

# 9.9. Hardware clock
info "9.9: Configuring hwclock..."
cat > /etc/adjtime << 'EOF'
0.0 0 0.0
0
UTC
EOF

# 10.1. Root password
info "10.1: Setting root password..."
warn "Please set root password manually: passwd root"

# 10.2. Create user
info "10.2: Creating default user..."
groupadd -g 1000 pitayaos
useradd -m -g pitayaos -G wheel,audio,video,storage,network,power,input -s /bin/bash pitayaos
warn "Please set user password manually: passwd pitayaos"

# 10.3. Sudo configuration
info "10.3: Configuring sudo..."
pacman -S --noconfirm sudo 2>/dev/null || apt install -y sudo 2>/dev/null || true
echo "%wheel ALL=(ALL:ALL) ALL" > /etc/sudoers.d/wheel
chmod 440 /etc/sudoers.d/wheel

# 10.4. GRUB Installation (UEFI)
info "10.4: Installing GRUB (UEFI)..."
mkdir -p /boot/efi/EFI/pitayaos
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=pitayaos --recheck --no-floppy

# 10.5. GRUB Installation (BIOS) - optional
info "10.5: Installing GRUB (BIOS)..."
grub-install --target=i386-pc --recheck /dev/sda 2>/dev/null || warn "BIOS GRUB install skipped (no /dev/sda)"

# 10.6. GRUB Configuration
info "10.6: Generating GRUB config..."
grub-mkconfig -o /boot/grub/grub.cfg

# 10.7. Initramfs (using dracut or mkinitcpio)
info "10.7: Creating initramfs..."
if command -v dracut &>/dev/null; then
    dracut --force --add "systemd" --kver "${KERNEL_VER}-pitayaos" /boot/initramfs-${KERNEL_VER}-pitayaos.img
elif command -v mkinitcpio &>/dev/null; then
    mkinitcpio -p linux
else
    warn "Neither dracut nor mkinitcpio found - initramfs not created"
fi

# 10.8. Enable essential services
info "10.8: Enabling essential services..."
systemctl enable systemd-networkd
systemctl enable systemd-resolved
systemctl enable systemd-timesyncd
systemctl enable systemd-journald
systemctl enable systemd-udevd
systemctl enable systemd-logind
systemctl enable systemd-vconsole-setup
systemctl enable systemd-modules-load
systemctl enable systemd-sysctl
systemctl enable systemd-random-seed
systemctl enable systemd-backlight
systemctl enable systemd-rfkill

# Hardware services
systemctl enable upower
systemctl enable udisks2
systemctl enable thermald
systemctl enable tlp

# 10.9. PitayaOS branding
info "10.9: Applying PitayaOS branding..."
cat > /etc/os-release << EOF
NAME="PitayaOS"
VERSION="${PITAYAOS_VERSION}"
ID=pitayaos
ID_LIKE=independent
PRETTY_NAME="PitayaOS ${PITAYAOS_VERSION}"
VERSION_ID="${PITAYAOS_VERSION}"
HOME_URL="https://github.com/BenicioDantas/PitayaOS"
SUPPORT_URL="https://github.com/BenicioDantas/PitayaOS/issues"
BUG_REPORT_URL="https://github.com/BenicioDantas/PitayaOS/issues"
ANSI_COLOR="35;1"
LOGO=pitaya.png
EOF

# PitayaOS version file
echo "${PITAYAOS_VERSION}" > /etc/pitayaos/version
mkdir -p /etc/pitayaos

# 10.10. Shell initialization
info "10.10: Configuring shell..."
cat > /etc/profile.d/pitayaos.sh << 'EOF'
# PitayaOS environment
export PITAYAOS_VERSION="0.1.0-alpha"
export PITAYAOS_CODENAME="dragonfruit"
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'
alias ..='cd ..'
alias ...='cd ../..'
EOF

# 10.11. Kernel parameters (sysctl)
info "10.11: Setting kernel parameters..."
cat > /etc/sysctl.d/99-pitayaos.conf << 'EOF'
# PitayaOS Kernel Hardening & Performance

# Memory management
vm.swappiness=10
vm.vfs_cache_pressure=50
vm.dirty_ratio=15
vm.dirty_background_ratio=5
vm.overcommit_memory=1
vm.overcommit_ratio=50

# Transparent Huge Pages
vm.transparent_hugepage=always

# Network
net.core.netdev_max_backlog=5000
net.core.somaxconn=1024
net.ipv4.tcp_fastopen=3
net.ipv4.tcp_slow_start_after_idle=0

# Security
kernel.dmesg_restrict=1
kernel.kptr_restrict=2
kernel.perf_event_paranoid=3
kernel.unprivileged_bpf_disabled=1
kernel.yama.ptrace_scope=1
vm.mmap_rnd_bits=32
vm.mmap_rnd_compat_bits=16
fs.protected_fifos=2
fs.protected_regular=2
fs.suid_dumpable=0
net.core.bpf_jit_harden=2

# Filesystem
fs.file-max=1000000
EOF

# 10.12. Modprobe configuration
info "10.12: Configuring kernel modules..."
cat > /etc/modules-load.d/pitayaos.conf << 'EOF'
# PitayaOS kernel modules
nvme
ahci
ext4
btrfs
vfat
efivarfs
fuse
loop
EOF

# 10.13. Udev rules for common hardware
info "10.13: Adding udev rules..."
cat > /etc/udev/rules.d/99-pitayaos.rules << 'EOF'
# PitayaOS udev rules

# Set permissions for input devices
KERNEL=="event*", MODE="0660", GROUP="input"

# Set permissions for framebuffer
KERNEL=="fb*", MODE="0660", GROUP="video"

# Set permissions for DRM
KERNEL=="dri/*", MODE="0660", GROUP="video"

# Set permissions for GPU
KERNEL=="renderD*", MODE="0660", GROUP="video"

# CPU frequency scaling
SUBSYSTEM=="cpu", ATTR{cpufreq/scaling_governor}="powersave"
EOF

# 10.14. Tmpfiles
info "10.14: Configuring tmpfiles..."
cat > /etc/tmpfiles.d/pitayaos.conf << 'EOF'
# PitayaOS tmpfiles
d /run/user/1000 0700 pitayaos pitayaos -
d /var/cache/pitayaos 0755 root root -
d /var/lib/pitayaos 0755 root root -
EOF

# 10.15. First boot service
info "10.15: Creating first-boot service..."
cat > /etc/systemd/system/pitayaos-firstboot.service << 'EOF'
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
EOF

mkdir -p /usr/lib/pitayaos
cat > /usr/lib/pitayaos/firstboot.sh << 'EOF'
#!/bin/bash
# PitayaOS First Boot Script

set -euo pipefail

echo "Running PitayaOS first boot setup..."

# Generate SSH host keys
if [ ! -f /etc/ssh/ssh_host_ed25519_key ]; then
    ssh-keygen -A
fi

# Enable SSH
systemctl enable sshd 2>/dev/null || true

# Set up firewall (if using nftables)
if command -v nft &>/dev/null; then
    nft list ruleset > /etc/nftables.conf 2>/dev/null || true
    systemctl enable nftables 2>/dev/null || true
fi

# Update font cache
fc-cache -f 2>/dev/null || true

# Update icon cache
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true

# Update desktop database
update-desktop-database /usr/share/applications 2>/dev/null || true

# Mark as configured
touch /etc/pitayaos/configured

echo "First boot setup complete!"
EOF

chmod +x /usr/lib/pitayaos/firstboot.sh
systemctl enable pitayaos-firstboot

# 10.16. Clean up
info "10.16: Final cleanup..."
rm -rf /tmp/*
rm -rf /var/tmp/*
find /var/log -type f -name "*.log" -exec truncate -s 0 {} \; 2>/dev/null || true

success "Chapter 9-10 complete! System configured."
warn "MANUAL STEPS REQUIRED:"
warn "1. Replace UUIDs in /etc/fstab with actual values (blkid)"
warn "2. Set root password: passwd root"
warn "3. Set user password: passwd pitayaos"
warn "4. Verify GRUB config: cat /boot/grub/grub.cfg"
warn "5. Verify initramfs exists: ls -la /boot/initramfs*"