#!/usr/bin/env bash
#
# XENos netinstall ISO builder.
#
# Builds a small live ISO. The target system is NOT embedded: Calamares installs
# packages from the Arch repositories (plus the local xenos-base package) over
# the network during installation.
#
# Must be run as root on an Arch Linux host (or in an Arch container/VM).
#
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

WORK_DIR="${WORK_DIR:-$SCRIPT_DIR/work}"
OUT_DIR="${OUT_DIR:-$SCRIPT_DIR/out}"
PROFILE_SRC="$SCRIPT_DIR/config/archiso"
PROFILE_BUILD="$WORK_DIR/profile"
ROOTFS_DIR="$WORK_DIR/base-rootfs"
BASEFS_IMAGE="$OUT_DIR/basefs.sfs"
LOCAL_REPO="${LOCAL_REPO:-$WORK_DIR/localrepo}"
KEEP_WORK="${KEEP_WORK:-0}"

CALAMARES_AUR_PKG="${CALAMARES_AUR_PKG:-calamares-git}"
CALAMARES_BUILD_DIR="$WORK_DIR/calamares"
XENOS_BASE_BUILD_DIR="$WORK_DIR/xenos-base"
BUILDER_USER="${BUILDER_USER:-xenos-builder}"
BUILDER_CREATED=0

# pacman/libalpm cannot handle spaces in file:// URLs.
LOCAL_REPO_URL="$LOCAL_REPO"
LOCAL_REPO_LINK=""
if [[ "$LOCAL_REPO" == *[[:space:]]* ]]; then
    LOCAL_REPO_LINK="/tmp/xenos-localrepo-$$"
    LOCAL_REPO_URL="$LOCAL_REPO_LINK"
fi

msg()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\n\033[1;33mWARNING:\033[0m %s\n' "$*" >&2; }
die()  { printf '\n\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

cleanup() {
    if [[ "$BUILDER_CREATED" == "1" ]]; then
        userdel -rf "$BUILDER_USER" >/dev/null 2>&1 || true
    fi
    if [[ -n "$LOCAL_REPO_LINK" ]]; then
        rm -f -- "$LOCAL_REPO_LINK" 2>/dev/null || true
    fi
    if [[ "$KEEP_WORK" != "1" && -d "$WORK_DIR" ]]; then
        rm -rf -- "$WORK_DIR"
    fi
}
trap cleanup EXIT

# ---------------------------------------------------------------------------
# Local packages: Calamares (AUR) and xenos-base (our own package)
# ---------------------------------------------------------------------------
prepare_builder() {
    if ! id -u "$BUILDER_USER" >/dev/null 2>&1; then
        msg "Creating unprivileged build user '$BUILDER_USER'"
        useradd --create-home --shell /bin/bash "$BUILDER_USER"
        BUILDER_CREATED=1
    fi
    BUILDER_HOME="$(getent passwd "$BUILDER_USER" | cut -d: -f6)"
    BUILDER_GROUP="$(id -gn "$BUILDER_USER")"
}

build_calamares() {
    local pkgdir="$CALAMARES_BUILD_DIR/$CALAMARES_AUR_PKG"
    local builder_home builder_group
    prepare_builder
    builder_home="$BUILDER_HOME"
    builder_group="$BUILDER_GROUP"

    msg "Installing Calamares build dependencies"
    pacman -S --needed --noconfirm --noprogressbar \
        base-devel git cmake ninja extra-cmake-modules \
        kcoreaddons kcrash kpmcore libpwquality polkit-qt6 \
        python python-yaml python-jsonschema pybind11 \
        qt6-base qt6-declarative qt6-svg qt6-tools qt6-translations \
        yaml-cpp libglvnd

    msg "Fetching $CALAMARES_AUR_PKG from the AUR"
    rm -rf -- "$CALAMARES_BUILD_DIR"
    install -d -o "$BUILDER_USER" -g "$builder_group" "$CALAMARES_BUILD_DIR" "$LOCAL_REPO"
    runuser -u "$BUILDER_USER" -- env HOME="$builder_home" \
        git clone --depth 1 \
        "https://aur.archlinux.org/${CALAMARES_AUR_PKG}.git" "$pkgdir"

    msg "Building $CALAMARES_AUR_PKG (this takes a while)"
    runuser -u "$BUILDER_USER" -- env HOME="$builder_home" \
        bash -c 'cd -- "$1" && makepkg --noconfirm --nodeps --nocheck --cleanbuild --force' \
        _ "$pkgdir"

    msg "Adding $CALAMARES_AUR_PKG to the local repository"
    cp -- "$pkgdir"/*.pkg.tar.* "$LOCAL_REPO/"
    repo-add --quiet "$LOCAL_REPO/xenos-local.db.tar.gz" "$LOCAL_REPO"/*.pkg.tar.*
    if [[ -n "$LOCAL_REPO_LINK" ]]; then
        ln -sfn -- "$LOCAL_REPO" "$LOCAL_REPO_LINK"
    fi
}

build_xenos_base() {
    local pkgdir="$XENOS_BASE_BUILD_DIR"
    local builder_home builder_group
    prepare_builder
    builder_home="$BUILDER_HOME"
    builder_group="$BUILDER_GROUP"

    msg "Building the xenos-base package"
    rm -rf -- "$pkgdir"
    install -d -o "$BUILDER_USER" -g "$builder_group" "$pkgdir" "$pkgdir/files" "$LOCAL_REPO"

    local d
    for d in identity fastfetch art desktop plymouth guide; do
        cp -a "$SCRIPT_DIR/config/$d" "$pkgdir/files/"
    done
    install -Dm644 "$SCRIPT_DIR/config/xenos-base/PKGBUILD" "$pkgdir/PKGBUILD"
    install -Dm644 "$SCRIPT_DIR/config/xenos-base/xenos-base.install" "$pkgdir/xenos-base.install"
    chown -R "$BUILDER_USER:$builder_group" "$pkgdir"

    # No --cleanbuild here: $startdir/files is not declared in source=().
    runuser -u "$BUILDER_USER" -- env HOME="$builder_home" \
        bash -c 'cd -- "$1" && makepkg --noconfirm --nodeps --nocheck --force' \
        _ "$pkgdir"

    msg "Adding xenos-base to the local repository"
    cp -- "$pkgdir"/*.pkg.tar.* "$LOCAL_REPO/"
    repo-add --quiet "$LOCAL_REPO/xenos-local.db.tar.gz" "$LOCAL_REPO"/*.pkg.tar.*
    if [[ -n "$LOCAL_REPO_LINK" ]]; then
        ln -sfn -- "$LOCAL_REPO" "$LOCAL_REPO_LINK"
    fi
}

# ---------------------------------------------------------------------------
# Checks
# ---------------------------------------------------------------------------
[[ $EUID -eq 0 ]] || die "Run this script as root (sudo ./build.sh)."

for cmd in mkarchiso pacman repo-add mksquashfs runuser; do
    command -v "$cmd" >/dev/null 2>&1 || die "Missing '$cmd'. Install archiso, arch-install-scripts and squashfs-tools."
done

[[ -f "$PROFILE_SRC/profiledef.sh" ]] || die "Profile not found: $PROFILE_SRC"
[[ -f "$SCRIPT_DIR/config/packages-rootfs.x86_64" ]] || die "Missing config/packages-rootfs.x86_64"
[[ -f "$SCRIPT_DIR/config/packages-live-net.x86_64" ]] || die "Missing config/packages-live-net.x86_64"

if [[ ! -s /etc/pacman.d/gnupg/pubring.gpg ]]; then
    msg "Initializing pacman keyring"
    pacman-key --init
    pacman-key --populate archlinux
fi

msg "Cleaning previous build"
rm -rf -- "$WORK_DIR" "$OUT_DIR"
mkdir -p -- "$WORK_DIR" "$OUT_DIR"

build_calamares
build_xenos_base

# ---------------------------------------------------------------------------
# Minimal base rootfs (pacman + our branding) for the online installer
# ---------------------------------------------------------------------------
msg "Building minimal base rootfs (this is small)"
mkdir -p -- "$ROOTFS_DIR"

# A temporary pacman.conf that also sees our local repository, so xenos-base
# can be installed into the base system at build time.
cp "$SCRIPT_DIR/config/pacman.conf" "$WORK_DIR/pacman-base.conf"
cat >> "$WORK_DIR/pacman-base.conf" <<EOF

[xenos-local]
SigLevel = Optional TrustAll
Server = file://$LOCAL_REPO_URL
EOF

pacstrap -C "$WORK_DIR/pacman-base.conf" -c -M "$ROOTFS_DIR" \
    base linux linux-firmware intel-ucode amd-ucode xenos-base

# Robust HTTPS mirrorlist for the online installer and the installed system.
install -Dm644 "$SCRIPT_DIR/config/identity/mirrorlist" \
    "$ROOTFS_DIR/etc/pacman.d/mirrorlist"
rm -f "$ROOTFS_DIR/etc/machine-id" "$ROOTFS_DIR/var/lib/dbus/machine-id" \
    "$ROOTFS_DIR/etc/fstab"
# networkcfg only copies live NetworkManager profiles when the target
# directory already exists; create it so Wi-Fi/Ethernet settings survive.
install -d -m 700 "$ROOTFS_DIR/etc/NetworkManager/system-connections"
find "$ROOTFS_DIR/var/log" -type f -delete 2>/dev/null || true
rm -rf "$ROOTFS_DIR/var/cache/pacman/pkg/"* 2>/dev/null || true

msg "Creating basefs.sfs"
mksquashfs "$ROOTFS_DIR" "$BASEFS_IMAGE" \
    -comp zstd -Xcompression-level 15 -b 1M -noappend -no-progress
chmod 644 "$BASEFS_IMAGE"
rm -rf -- "$ROOTFS_DIR"

# ---------------------------------------------------------------------------
# Live ISO profile
# ---------------------------------------------------------------------------
msg "Staging archiso profile"
cp -a "$PROFILE_SRC" "$PROFILE_BUILD"

# Small base rootfs used by unpackfs (contains pacman + xenos-base).
install -Dm644 "$BASEFS_IMAGE" "$PROFILE_BUILD/airootfs/opt/xenos/basefs.sfs"

# Full Plasma live session + Calamares, instead of the offline payload.
cp "$SCRIPT_DIR/config/packages-live-net.x86_64" "$PROFILE_BUILD/packages.x86_64"

# Netinstall branding: "xenos-net" ISO name, label for robust boot search.
sed -i \
    -e 's/^iso_name="xenos"/iso_name="xenos-net"/' \
    -e 's/^iso_label="XENOS"/iso_label="XENOSNET"/' \
    -e 's/^iso_application=.*/iso_application="XENos Linux Net Install Medium"/' \
    "$PROFILE_BUILD/profiledef.sh"

# Keep unpackfs (it unpacks our small base rootfs with pacman inside), then
# add the packages module after it. networkcfg goes first so the target has
# DNS and a working mirrorlist when pacman starts downloading.
SETTINGS="$PROFILE_BUILD/airootfs/etc/calamares/settings.conf"
sed -i '/^  - id: machineid$/i\  - id: packages\n    module: packages\n    config: packages.conf' "$SETTINGS"
sed -i '/^[[:space:]]*- networkcfg$/d' "$SETTINGS"
sed -i '/^[[:space:]]*- unpackfs$/a\      - networkcfg\n      - packages' "$SETTINGS"
sed -i '/^[[:space:]]*- packages$/a\      - plymouthcfg' "$SETTINGS"

# Generate the packages module config from the target package list.
msg "Generating Calamares package list"
{
    printf '%s\n' \
        '---' \
        'backend: pacman' \
        'skip_if_no_internet: false' \
        'update_db: true' \
        'update_system: true' \
        'pacman:' \
        '  num_retries: 2' \
        '  needed_only: true' \
        'operations:' \
        '  - install:'
    grep -vE '^[[:space:]]*(#|$)' "$SCRIPT_DIR/config/packages-rootfs.x86_64" \
        | sed 's/^[[:space:]]*/    - /'
} > "$PROFILE_BUILD/airootfs/etc/calamares/modules/packages.conf"

# Live session pacman also gets the robust mirrorlist.
install -Dm644 "$SCRIPT_DIR/config/identity/mirrorlist" \
    "$PROFILE_BUILD/airootfs/etc/pacman.d/mirrorlist"

# The local repository contains calamares-git and xenos-base.
cat >> "$PROFILE_BUILD/pacman.conf" <<EOF

[xenos-local]
SigLevel = Optional TrustAll
Server = file://$LOCAL_REPO_URL
EOF

# The same branding is present in the live session (small files only).
DESKTOP_SRC="$SCRIPT_DIR/config/desktop"
install -Dm644 "$SCRIPT_DIR/config/fastfetch/logo.txt" \
    "$PROFILE_BUILD/airootfs/usr/share/xenos/fastfetch/logo.txt"
install -Dm644 "$SCRIPT_DIR/config/fastfetch/config.jsonc" \
    "$PROFILE_BUILD/airootfs/usr/share/xenos/fastfetch/config.jsonc"
install -Dm644 "$SCRIPT_DIR/config/fastfetch/config.jsonc" \
    "$PROFILE_BUILD/airootfs/etc/skel/.config/fastfetch/config.jsonc"
install -Dm755 "$SCRIPT_DIR/config/fastfetch/xenosfetch" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenosfetch"

install -Dm644 "$SCRIPT_DIR/config/art/wallpaper.png" \
    "$PROFILE_BUILD/airootfs/usr/share/wallpapers/xenos/contents/images/1920x1080.png"
install -Dm644 "$DESKTOP_SRC/XENos.colors" \
    "$PROFILE_BUILD/airootfs/usr/share/color-schemes/XENos.colors"
for tool in xenos-update xenos-info xenos-firstboot; do
    install -Dm755 "$DESKTOP_SRC/$tool" "$PROFILE_BUILD/airootfs/usr/local/bin/$tool"
done
install -Dm644 "$DESKTOP_SRC/zshrc" "$PROFILE_BUILD/airootfs/etc/skel/.zshrc"
install -Dm644 "$DESKTOP_SRC/starship.toml" \
    "$PROFILE_BUILD/airootfs/etc/skel/.config/starship.toml"
install -Dm644 "$DESKTOP_SRC/xenos-firstboot.desktop" \
    "$PROFILE_BUILD/airootfs/etc/skel/.config/autostart/xenos-firstboot.desktop"

install -Dm644 "$SCRIPT_DIR/config/guide/index.html" \
    "$PROFILE_BUILD/airootfs/usr/share/xenos/guide/index.html"
install -Dm755 "$SCRIPT_DIR/config/guide/xenos-guide" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-guide"
install -Dm644 "$SCRIPT_DIR/config/guide/xenos-guide.desktop" \
    "$PROFILE_BUILD/airootfs/usr/share/applications/xenos-guide.desktop"

# Plasma Login Manager branding (same drop-ins as the xenos-base package).
install -Dm644 "$SCRIPT_DIR/config/identity/plasmalogin-xenos.conf" \
    "$PROFILE_BUILD/airootfs/etc/plasmalogin.conf.d/10-xenos.conf"
install -Dm755 "$DESKTOP_SRC/xenos-login-branding" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-login-branding"
install -Dm644 "$DESKTOP_SRC/plasmalogin-branding.conf" \
    "$PROFILE_BUILD/airootfs/usr/lib/systemd/system/plasmalogin.service.d/10-xenos-branding.conf"

chmod 755 "$PROFILE_BUILD/airootfs/root/customize_airootfs.sh" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/start-calamares" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-live-autostart" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-network-setup" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenosfetch" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-update" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-info" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-firstboot" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-guide" \
    "$PROFILE_BUILD/airootfs/usr/local/bin/xenos-login-branding"
chmod 440 "$PROFILE_BUILD/airootfs/etc/sudoers.d/10-live"

msg "Building ISO"
mkarchiso -v -w "$WORK_DIR/mkarchiso" -o "$OUT_DIR" "$PROFILE_BUILD"

msg "Done"
ls -lh "$OUT_DIR"
printf '\nNetinstall ISO is in %s\n' "$OUT_DIR"
