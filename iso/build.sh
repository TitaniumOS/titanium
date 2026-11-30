#!/usr/bin/env bash
# Assembles the Titanium live installation ISO with live-build.
#
#   ./build.sh [NAME]                     # NAME defaults to titanium-<arch>
#   TITANIUM_ARCHIVE_URL=http://... ./build.sh
#
# The desktop comes from the Titanium APT archive named in
# config/archives/titanium.list.chroot; TITANIUM_ARCHIVE_URL overrides its
# address for the build alone (a CI build against another signed archive),
# by rewriting that list. The list is chroot-only, so nothing build-time
# reaches the installed system: there, the titanium-desktop metapackage
# installs the public archive's source. The base system is Debian 13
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

# A build-time archive address: the chroot-only list is rewritten to it, so
# the ISO is built against exactly the archive the caller prepared, and the
# installed system keeps the public source the metapackage installs.
if [[ -n "${TITANIUM_ARCHIVE_URL:-}" ]]; then
    suite="$(awk '{ for (i = 1; i <= NF; i++) if ($1 == "deb") { print $4; exit } }' config/archives/titanium.list.chroot)"
    echo "Building against $TITANIUM_ARCHIVE_URL (suite $suite) instead of the published archive."
    printf 'deb [signed-by=/usr/share/keyrings/titanium-archive-keyring.gpg] %s %s main\n' \
        "$TITANIUM_ARCHIVE_URL" "$suite" > config/archives/titanium.list.chroot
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
