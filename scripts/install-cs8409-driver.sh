#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# install-cs8409-driver.sh — install the reviewed davidjo/snd_hda_macbookpro
# driver for Apple CS8409 speakers on Ubuntu, pinned to the reviewed commit,
# from a root-owned folder. Run with sudo. Reboot afterwards.
#
# Re-run it after a kernel update if the speakers go silent again.

set -euo pipefail

REPO_URL="https://github.com/davidjo/snd_hda_macbookpro.git"
REVIEWED_COMMIT="1931615"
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

kver_full=$(uname -r)
kver=${kver_full%%-*}

echo "==> Installing build tools and the Ubuntu kernel source for $kver"
apt-get update
apt-get install -y build-essential git dkms "linux-headers-$kver_full" \
  || die "could not install build tools / headers"
apt-get install -y "linux-source-$kver" \
  || die "no linux-source-$kver package: HWE and custom kernels are not supported by this driver's installer"

echo "==> Getting the driver at the reviewed commit $REVIEWED_COMMIT"
if [ -d "$DEST/.git" ]; then
  git -C "$DEST" fetch --quiet origin
else
  git clone --quiet "$REPO_URL" "$DEST"
fi
git -C "$DEST" -c advice.detachedHead=false checkout --quiet "$REVIEWED_COMMIT"
chown -R root:root "$DEST"
chmod -R go-w "$DEST"

echo "==> Building and installing with DKMS (the first step can take several minutes)"
cd "$DEST"
./install.cirrus.driver.sh -i

echo
echo "Done. Reboot to load the new driver:  sudo reboot"
echo "Then check it with:                   ./check-cs8409.sh"
