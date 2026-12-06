#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# install-cs8409-driver.sh — install the Apple CS8409 speaker driver on Ubuntu
# from OUR reviewed copy (vendor/snd_hda_macbookpro, upstream commit 1931615
# of davidjo/snd_hda_macbookpro, GPL-2.0), into a root-owned folder. Nothing
# is downloaded from the upstream repository. Run with sudo. Reboot afterwards.
#
# Before installing it checks (read-only) whether upstream has changed, so the
# changes can be reviewed; it still installs our copy either way.
#
# Re-run it after a kernel update if the speakers go silent again.

set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SITE_TARBALL="https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz"
DEST="/opt/snd_hda_macbookpro"

die() { echo "error: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "run this with sudo: sudo $0"

. /etc/os-release
case "${ID:-} ${ID_LIKE:-}" in
  *ubuntu*) ;;
  *) die "this script supports Ubuntu (and Ubuntu-based distros) only; see the guide for other distros" ;;
esac

grep -qs 'Cirrus Logic CS8409' /proc/asound/card*/codec#* \
  || die "no Cirrus Logic CS8409 codec found: this fix does not apply to this machine"

# Our copy: next to this script (from the tarball or a checkout), else from our site.
VENDOR="$HERE/../vendor/snd_hda_macbookpro"
if [ ! -f "$VENDOR/UPSTREAM" ]; then
  echo "==> Getting our copy of the driver from mac.learnlinuxforwork.com"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "$SITE_TARBALL" | tar -xz -C "$tmp" || die "could not download $SITE_TARBALL"
  VENDOR="$tmp/linux-on-mac/vendor/snd_hda_macbookpro"
  [ -f "$VENDOR/UPSTREAM" ] || die "the downloaded archive has no vendor/snd_hda_macbookpro"
fi
PINNED=$(awk -F= '/^UPSTREAM_COMMIT=/ {print $2}' "$VENDOR/UPSTREAM")
echo "==> Using our reviewed copy (upstream commit ${PINNED:0:7})"

if [ -x "$HERE/check-upstream-cs8409.sh" ] && [ -f "$HERE/../vendor/snd_hda_macbookpro/UPSTREAM" ]; then
  echo "==> Checking upstream for changes (informational)"
  "$HERE/check-upstream-cs8409.sh" || true
fi

kver_full=$(uname -r)
kver=${kver_full%%-*}

echo "==> Installing build tools and the Ubuntu kernel source for $kver"
apt-get update
apt-get install -y build-essential dkms "linux-headers-$kver_full" \
  || die "could not install build tools / headers"
apt-get install -y "linux-source-$kver" \
  || die "no linux-source-$kver package: HWE and custom kernels are not supported by this driver's installer"

echo "==> Copying the driver to $DEST (root-owned)"
if [ -d "$DEST" ] && [ -x "$DEST/install.cirrus.driver.sh" ]; then
  # an earlier install (possibly an upstream git clone): remove its DKMS module first
  (cd "$DEST" && ./install.cirrus.driver.sh -r) >/dev/null 2>&1 || true
fi
rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$VENDOR"/. "$DEST"/
chown -R root:root "$DEST"
chmod -R go-w "$DEST"

echo "==> Building and installing with DKMS (the first step can take several minutes)"
cd "$DEST"
./install.cirrus.driver.sh -i

echo
echo "Done. Reboot to load the new driver:  sudo reboot"
echo "Then check it with:                   ./check-cs8409.sh"
