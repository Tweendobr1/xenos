#!/usr/bin/env bash
#
# Runs inside the live airootfs chroot at the end of the archiso build.
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Locales
# ---------------------------------------------------------------------------
for loc in "en_US.UTF-8 UTF-8" "ru_RU.UTF-8 UTF-8"; do
    grep -qxF "$loc" /etc/locale.gen 2>/dev/null || echo "$loc" >> /etc/locale.gen
    sed -i "s/^#${loc}/${loc}/" /etc/locale.gen
done
locale-gen

printf 'LANG=en_US.UTF-8\n' > /etc/locale.conf
printf 'KEYMAP=us\n' > /etc/vconsole.conf

# Two layouts in the live session: US and Russian, Alt+Shift to switch.
if command -v localectl >/dev/null 2>&1; then
    localectl set-x11-keymap us,ru pc105 "" grp:alt_shift_toggle 2>/dev/null || true
fi

# ---------------------------------------------------------------------------
# Live user
# ---------------------------------------------------------------------------
# Plasma Login Manager autologin expects this group to exist.
getent group autologin >/dev/null 2>&1 || groupadd -r autologin

if ! id liveuser >/dev/null 2>&1; then
    useradd -m \
        -G wheel,audio,video,optical,storage,network,lp,autologin \
        -s /bin/bash \
        liveuser
else
    usermod -aG autologin liveuser 2>/dev/null || true
fi
passwd -d liveuser >/dev/null 2>&1 || true

install -d -m 700 -o liveuser -g liveuser /home/liveuser
install -d -m 755 -o liveuser -g liveuser /home/liveuser/Desktop
install -d -m 700 -o liveuser -g liveuser /home/liveuser/.config

# Installer shortcut on the desktop of the KDE Plasma live session.
cat > /home/liveuser/Desktop/install-xenos.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Install XENos
Comment=Install XENos Linux on this computer
Exec=/usr/local/bin/start-calamares
Icon=calamares
Terminal=false
Categories=System;
StartupNotify=true
EOF
chmod 755 /home/liveuser/Desktop/install-xenos.desktop

# XENos fastfetch with the XENos ASCII logo, ready in the live session.
install -d -m 700 -o liveuser -g liveuser /home/liveuser/.config/fastfetch
install -m 644 -o liveuser -g liveuser \
    /etc/skel/.config/fastfetch/config.jsonc \
    /home/liveuser/.config/fastfetch/config.jsonc

# The live Plasma session starts the installer automatically. The first-login
# wallpaper/guide job from /etc/skel is meant for installed systems only.
rm -f /home/liveuser/.config/autostart/xenos-firstboot.desktop
install -d -m 700 -o liveuser -g liveuser /home/liveuser/.config/autostart
cat > /home/liveuser/.config/autostart/xenos-live-installer.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=XENos Setup
Comment=Start the XENos installer
Exec=/usr/local/bin/xenos-live-autostart
Icon=calamares
Terminal=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF
chmod 644 /home/liveuser/.config/autostart/xenos-live-installer.desktop

# Do not pop up the Plasma Welcome wizard on the live desktop: the installer
# should be what appears in front of the user.
if welcome_version=$(pacman -Q plasma-welcome 2>/dev/null | awk '{print $2}' | cut -d- -f1) && [ -n "$welcome_version" ]; then
    cat > /home/liveuser/.config/plasma-welcomerc <<EOF
[General]
LastSeenVersion=$welcome_version
LiveEnvironment=false
EOF
    chmod 644 /home/liveuser/.config/plasma-welcomerc
fi

# Do not lock the session while the installer is running.
cat > /home/liveuser/.config/kscreenlockerrc <<'EOF'
[Daemon]
Autolock=false
LockOnResume=false
EOF

chown -R liveuser:liveuser /home/liveuser

# ---------------------------------------------------------------------------
# Calamares: unpackfs
# ---------------------------------------------------------------------------
# The live root is an overlayfs with a small tmpfs upper layer (cowspace).
# unpackfs mounts basefs.sfs with "mount -o loop" (read-write), which makes
# overlayfs copy-up the whole 850 MB image into cowspace and fail with ENOSPC
# ("failed to set up loop device"). Mount the squashfs image read-only
# instead: squashfs is read-only anyway, and a read-only loop device does not
# trigger copy-up on overlayfs.
UNPACKFS_PY=/usr/lib/calamares/modules/unpackfs/main.py
if [ -f "$UNPACKFS_PY" ]; then
    sed -i 's|mount(self.source, imgmountdir, self.sourcefs, "loop")|mount(self.source, imgmountdir, self.sourcefs, "loop,ro")|' "$UNPACKFS_PY"
    if ! grep -q 'mount(self.source, imgmountdir, self.sourcefs, "loop,ro")' "$UNPACKFS_PY"; then
        echo "ERROR: failed to patch unpackfs to mount basefs.sfs read-only" >&2
        exit 1
    fi
fi

# ---------------------------------------------------------------------------
# Services for the live session
# ---------------------------------------------------------------------------
# The live image ships /etc/machine-id = "uninitialized", which makes
# systemd-firstboot open an interactive text prompt on tty1 before the login
# manager. The live session is preconfigured, so mask the unit.
ln -sfn /dev/null /etc/systemd/system/systemd-firstboot.service
systemctl enable NetworkManager.service 2>/dev/null || true
systemctl enable bluetooth.service 2>/dev/null || true
systemctl enable plasmalogin.service 2>/dev/null || true
systemctl set-default graphical.target 2>/dev/null || true

# A friendly hint on text consoles.
cat > /etc/motd <<'EOF'

  XENos Linux - live session
  The KDE Plasma desktop and the installer start automatically.
  If the installer does not start, launch "Install XENos" from the application menu.

EOF
