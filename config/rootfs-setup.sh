#!/usr/bin/env bash
#
# Runs inside the target rootfs chroot during the ISO build.
# Sets safe defaults; Calamares overwrites the user-specific values
# (hostname, locale, timezone, keyboard, users) during installation.
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Distribution identity
# ---------------------------------------------------------------------------
cat > /etc/os-release <<'EOF'
NAME="XENos Linux"
PRETTY_NAME="XENos Linux (Arch Linux based)"
ID=xenos
ID_LIKE=arch
BUILD_ID=rolling
ANSI_COLOR="38;2;225;29;46"
HOME_URL="https://xenos.example.org/"
DOCUMENTATION_URL="https://xenos.example.org/docs"
SUPPORT_URL="https://xenos.example.org/support"
BUG_REPORT_URL="https://xenos.example.org/issues"
LOGO=xenos-logo
EOF

cat > /etc/lsb-release <<'EOF'
DISTRIB_ID=XENos
DISTRIB_RELEASE=rolling
DISTRIB_CODENAME=xenos
DISTRIB_DESCRIPTION="XENos Linux"
EOF

cat > /etc/issue <<'EOF'
XENos Linux \r (\l)
EOF

# ---------------------------------------------------------------------------
# Locale and console
# ---------------------------------------------------------------------------
for loc in "en_US.UTF-8 UTF-8" "ru_RU.UTF-8 UTF-8"; do
    grep -qxF "$loc" /etc/locale.gen 2>/dev/null || echo "$loc" >> /etc/locale.gen
    sed -i "s/^#${loc}/${loc}/" /etc/locale.gen
done
locale-gen

printf 'LANG=en_US.UTF-8\n' > /etc/locale.conf
printf 'KEYMAP=us\n' > /etc/vconsole.conf

# ---------------------------------------------------------------------------
# Time, hostname, hosts
# ---------------------------------------------------------------------------
ln -sf /usr/share/zoneinfo/UTC /etc/localtime
hwclock --systohc --utc 2>/dev/null || true

printf 'xenos\n' > /etc/hostname
cat > /etc/hosts <<'EOF'
127.0.0.1   localhost
::1         localhost
127.0.1.1   xenos.localdomain xenos
EOF

# Fallback resolver. NetworkManager manages this after the first boot.
if [[ ! -e /etc/resolv.conf ]]; then
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > /etc/resolv.conf
fi

# ---------------------------------------------------------------------------
# Pacman keyring (needed for installing packages after installation)
# ---------------------------------------------------------------------------
if [[ ! -s /etc/pacman.d/gnupg/pubring.gpg ]]; then
    pacman-key --init
    pacman-key --populate archlinux
fi

# ---------------------------------------------------------------------------
# XENos Plymouth splash theme (written before initramfs generation).
mkdir -p /etc/plymouth
cat > /etc/plymouth/plymouthd.conf <<'EOF'
[Daemon]
Theme=xenos
ShowDelay=0
EOF

# ---------------------------------------------------------------------------
# Initramfs: make sure btrfs is available even if the user chooses btrfs.
# Calamares regenerates the initramfs after writing /etc/fstab.
# ---------------------------------------------------------------------------
if [[ -f /etc/mkinitcpio.conf ]]; then
    sed -i 's/^MODULES=.*/MODULES=(btrfs)/' /etc/mkinitcpio.conf
    # Plymouth must be in the initramfs to show the boot splash.
    if grep -q '^HOOKS=' /etc/mkinitcpio.conf; then
        sed -i 's/^HOOKS=.*/HOOKS=(base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck)/' /etc/mkinitcpio.conf
    fi
    mkinitcpio -P
fi

# ---------------------------------------------------------------------------
# Services
# ---------------------------------------------------------------------------
systemctl enable NetworkManager.service 2>/dev/null || true
systemctl enable plasmalogin.service 2>/dev/null || true
systemctl enable bluetooth.service 2>/dev/null || true
systemctl enable cups.socket 2>/dev/null || true

# Branded GRUB. Calamares installs GRUB and runs grub-mkconfig later.
if [[ -f /etc/default/grub ]]; then
    sed -i 's/^GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR="XENos"/' /etc/default/grub
    sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=5/' /etc/default/grub
    printf '\nGRUB_BACKGROUND="/usr/share/xenos/grub-background.png"\n' >> /etc/default/grub
    sed -i 's/^GRUB_COLOR_NORMAL=.*/GRUB_COLOR_NORMAL="light-gray\/black"/' /etc/default/grub
    sed -i 's/^GRUB_COLOR_HIGHLIGHT=.*/GRUB_COLOR_HIGHLIGHT="light-red\/black"/' /etc/default/grub
fi

# XENos shell defaults: root also uses zsh, like users created by Calamares.
if command -v zsh >/dev/null 2>&1; then
    usermod -s /bin/zsh root 2>/dev/null || true
fi

# Welcome banner on virtual consoles and in terminals.
cat > /etc/motd <<'EOF'

  XENos Linux
  ───────────
  Arch Linux base  /  KDE Plasma  /  XENos Setup

  Commands: xenos-info, xenosfetch, xenos-update

EOF

# ---------------------------------------------------------------------------
# Clean machine-specific state. Calamares creates fresh values.
# ---------------------------------------------------------------------------
rm -f /etc/machine-id /var/lib/dbus/machine-id
rm -f /etc/fstab
rm -rf /var/cache/pacman/pkg/* 2>/dev/null || true
find /var/log -type f -delete 2>/dev/null || true
