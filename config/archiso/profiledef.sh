#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="xenos"
iso_label="XENOS"
iso_publisher="XENos Linux <https://xenos.example.org>"
iso_application="XENos Linux Live/Install Medium"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')

file_permissions=(
  ["/opt/xenos/basefs.sfs"]="0:0:644"
  ["/etc/mkinitcpio.conf.d/archiso.conf"]="0:0:644"
  ["/etc/pacman.d/mirrorlist"]="0:0:644"
  ["/etc/shadow"]="0:0:400"
  ["/etc/sudoers.d/10-live"]="0:0:440"
  ["/root"]="0:0:750"
  ["/root/customize_airootfs.sh"]="0:0:755"
  ["/usr/local/bin/start-calamares"]="0:0:755"
  ["/usr/local/bin/xenos-live-autostart"]="0:0:755"
  ["/usr/local/bin/xenos-network-setup"]="0:0:755"
  ["/usr/local/bin/xenosfetch"]="0:0:755"
  ["/usr/local/bin/xenos-info"]="0:0:755"
  ["/usr/local/bin/xenos-update"]="0:0:755"
  ["/usr/local/bin/xenos-firstboot"]="0:0:755"
  ["/usr/local/bin/xenos-guide"]="0:0:755"
  ["/usr/share/applications/xenos-guide.desktop"]="0:0:644"
  ["/usr/share/xenos/guide/index.html"]="0:0:644"
  ["/usr/share/xenos/fastfetch/logo.txt"]="0:0:644"
  ["/usr/share/wallpapers/xenos/contents/images/1920x1080.png"]="0:0:644"
  ["/usr/share/color-schemes/XENos.colors"]="0:0:644"
  ["/etc/skel/.zshrc"]="0:0:644"
  ["/etc/skel/.config/fastfetch/config.jsonc"]="0:0:644"
  ["/etc/skel/.config/starship.toml"]="0:0:644"
  ["/etc/skel/.config/autostart/xenos-firstboot.desktop"]="0:0:644"
)
