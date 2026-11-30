#!/usr/bin/env bash
# Assembles the Titanium live installation ISO with live-build.
#
#   ./build.sh [NAME]                     # NAME defaults to titanium-<arch>
#   TITANIUM_ARCHIVE_URL=http://... ./build.sh
#
# The desktop comes from the Titanium APT archive whose source file
# config/includes.chroot_before_packages/etc/apt/sources.list.d/
# titanium.sources names — the public archive at
# https://titaniumos.github.io/packaging, verified with the keyring beside
# it, both arriving before the package phase installs anything. The file is
# the one the titanium-desktop metapackage owns, so dpkg replaces it with
# the identical canonical source during the install; TITANIUM_ARCHIVE_URL
# rewrites the address for the build alone, and the installed system still
# ends with the metapackage's public source. The base system is Debian 13
# trixie.
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "This script must be run as root." >&2
    exit 1
fi

cd "$(dirname "$0")"

ARCH="$(dpkg --print-architecture)"
# A BIOS-bootable hybrid image exists only for amd64; arm64 boots UEFI alone.
if [[ "$ARCH" == amd64 ]]; then
    IMAGE=iso-hybrid
    OPTIONS=()
    ISO="live-image-$ARCH.hybrid.iso"
else
    IMAGE=iso
    OPTIONS=(--bootloaders grub-efi)
    ISO="live-image-$ARCH.iso"
fi

NAME="${1:-titanium-$ARCH}"
VERSION="${TITANIUM_VERSION:-}"

# A build-time archive address: the source file is rewritten to it, so the
# ISO is built against exactly the archive the caller prepared, while the
# installed system keeps the public source the metapackage installs.
ARCHIVE_SOURCE="config/includes.chroot_before_packages/etc/apt/sources.list.d/titanium.sources"
if [[ -n "${TITANIUM_ARCHIVE_URL:-}" ]]; then
    suite="$(awk -F': ' '/^Suites:/ { print $2; exit }' "$ARCHIVE_SOURCE")"
    echo "Building against $TITANIUM_ARCHIVE_URL (suite $suite) instead of the published archive."
    sed -i "s|^URIs: .*|URIs: $TITANIUM_ARCHIVE_URL|" "$ARCHIVE_SOURCE"
fi

lb clean --purge || true

lb config \
    --mode debian \
    --distribution trixie \
    --architecture "$ARCH" \
    --binary-image "$IMAGE" \
    "${OPTIONS[@]}" \
    --archive-areas "main contrib non-free-firmware" \
    --apt-recommends false \
    --debootstrap-options "--include=ca-certificates" \
    --bootappend-live "boot=live components quiet loglevel=3 splash plymouth.force-scale=1 vt.global_cursor_default=0 username=titanium hostname=titanium nouveau.atomic=1" \
    --iso-application "Titanium${VERSION:+ $VERSION}" \
    --iso-publisher "Titanium; https://titaniumos.github.io/" \
    --iso-volume "Titanium${VERSION:+ $VERSION} $ARCH"

lb build

if [[ ! -f "$ISO" ]]; then
    echo "Expected ISO was not produced: $ISO" >&2
    exit 1
fi

mv "$ISO" "$NAME.iso"
if [[ -f "live-image-$ARCH.packages" ]]; then
    mv "live-image-$ARCH.packages" "$NAME.packages"
fi

echo "==> $NAME.iso"
