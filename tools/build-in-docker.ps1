$ErrorActionPreference = 'Stop'

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "Docker Desktop is not installed. Install it from https://www.docker.com/products/docker-desktop/ and restart PowerShell."
}

$outHost = Join-Path $root 'out'
New-Item -ItemType Directory -Force -Path $outHost | Out-Null

Write-Host "Building XENos ISO in an Arch Linux container..."
Write-Host "The project is copied into the container's own ext4 filesystem first:"
Write-Host "NTFS is case-insensitive, so /usr/lib/xorg (from xf86-input-libinput)"
Write-Host "and /usr/lib/Xorg (from xorg-server) collide on a Windows bind mount."
Write-Host "This takes a long time (30-60 min) and needs internet."
Write-Host ""

# /src  -> read-only project from Windows
# /build -> native container filesystem (case-sensitive), where we actually build
# /out  -> only the finished ISO goes back to Windows
$cmd = @'
set -euo pipefail
pacman -Syu --noconfirm
pacman -S --needed --noconfirm archiso squashfs-tools arch-install-scripts syslinux dosfstools mtools libisoburn
mkdir -p /build /out
cp -a /src/. /build/
rm -rf /build/work /build/out
chmod +x /build/build.sh \
  /build/config/archiso/airootfs/root/customize_airootfs.sh \
  /build/config/archiso/airootfs/usr/local/bin/start-calamares \
  /build/config/archiso/airootfs/usr/local/bin/xenos-live-autostart \
  /build/config/archiso/airootfs/usr/local/bin/xenos-network-setup \
  /build/config/fastfetch/xenosfetch \
  /build/config/guide/xenos-guide
cd /build
./build.sh
cp -f /build/out/*.iso /out/
'@

# A named volume keeps downloaded packages between rebuilds, so the next
# customisation rebuild is much faster. The container itself is still fresh.
docker run --rm --privileged -v "${root}:/src:ro" -v "${outHost}:/out" -v "xenos-pacman-cache:/var/cache/pacman/pkg" -w /build archlinux:latest bash -lc $cmd

$iso = Get-ChildItem -Path $outHost -Filter '*.iso' -ErrorAction SilentlyContinue
if ($iso) {
    Write-Host ""
    Write-Host "ISO ready:"
    $iso | Select-Object Name, @{ n = 'SizeGB'; e = { [math]::Round($_.Length / 1GB, 2) } }
} else {
    Write-Warning "No ISO found in out/. Check the build log above."
}
