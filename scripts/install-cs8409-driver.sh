#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# install-cs8409-driver.sh — Linux-on-Mac baseline: built-in speakers.
#
# Brings a used Intel Mac up to the Linux-on-Mac audio baseline.
# Supported: Ubuntu 26.04 LTS, RHEL 10.2, Rocky Linux 10 (NixOS 26.05 uses the
# NixOS module instead: see scripts/install-nixos.sh).
# It checks that this is Apple Mac hardware with the Cirrus CS8409 chip, installs
# the build tools and kernel headers (and Ubuntu's kernel source), copies the
# third-party speaker driver from OUR reviewed copy (vendor/snd_hda_macbookpro:
# davidjo's code at upstream commit 1931615, unmodified, GPL-2.0) into a
# root-owned folder, and has DKMS build and install it. Nothing is downloaded
# from the driver's own repository. Run with sudo, then reboot.
# Re-run it after a kernel update if the speakers go silent again.
#
# Before installing it checks (read-only) whether upstream has changed since our
# copy was reviewed; it installs our copy either way.
#
# This script is original work of Shea's Tech, LLC. The driver it installs is
# davidjo's work under its own license. Credits are printed at the end.

set -euo pipefail

SITE_TARBALL="https://mac.learnlinuxforwork.com/downloads/linux-on-mac.tar.gz"
DEST="/opt/snd_hda_macbookpro"
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

die() { echo "error: $*" >&2; exit 1; }
step() { echo; echo "==> $*"; }

credits() {
  cat <<'CREDITS'

Credits
  Speaker driver: snd_hda_macbookpro by davidjo and contributors, GPL-2.0.
  https://github.com/davidjo/snd_hda_macbookpro
  Installed from Learn Linux for Work's unmodified, reviewed copy of it, which
  keeps its GPL-2.0 license. This installer is original Learn Linux for Work
  work. Apple, iMac and MacBook Pro are trademarks of Apple Inc.
  Cirrus Logic is a trademark of Cirrus Logic, Inc.
CREDITS
}

[ "$(id -u)" -eq 0 ] || die "run this with sudo: sudo $0"

step "Checking this machine against the Linux-on-Mac audio baseline"
[ "$(uname -m)" = x86_64 ] \
  || die "this fix is for Intel Macs (x86_64) only; this is $(uname -m). Apple Silicon (M1 and later) Macs need Asahi Linux instead: https://asahilinux.org"
[ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" = "Apple Inc." ] \
  || die "this is not Apple Mac hardware: Linux-on-Mac covers Apple Macs only"
grep -qs 'Cirrus Logic CS8409' /proc/asound/card*/codec#* \
  || die "no Cirrus Logic CS8409 audio chip found: this fix does not apply to this Mac"
# shellcheck disable=SC1091
. /etc/os-release
ver="${VERSION_ID:-0}"; major="${ver%%.*}"; minor="${ver#*.}"; [ "$minor" = "$ver" ] && minor=0
case "${ID:-}" in
  ubuntu) [ "$ver" = "26.04" ] && os=ubuntu ;;
  rhel)   [ "$major" = 10 ] && [ "${minor%%.*}" -ge 2 ] && os=rhel ;;
  rocky)  [ "$major" = 10 ] && os=rocky ;;
  nixos)  die "on NixOS, use the NixOS module instead: ./scripts/install-nixos.sh (no sudo)" ;;
esac
[ -n "${os:-}" ] || die "unsupported system: ${PRETTY_NAME:-unknown}. Supported: Ubuntu 26.04 LTS, RHEL 10.2, Rocky Linux 10, NixOS 26.05"
echo "Apple $(cat /sys/class/dmi/id/product_name) with Cirrus CS8409 on ${PRETTY_NAME}: OK"

# Our copy: next to this script (from the tarball or a checkout), else from our site.
VENDOR="$HERE/../vendor/snd_hda_macbookpro"
if [ ! -f "$VENDOR/UPSTREAM" ]; then
  step "Getting our copy of the driver from mac.learnlinuxforwork.com"
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "$SITE_TARBALL" | tar -xz -C "$tmp" || die "could not download $SITE_TARBALL"
  VENDOR="$tmp/linux-on-mac/vendor/snd_hda_macbookpro"
  [ -f "$VENDOR/UPSTREAM" ] || die "the downloaded archive has no vendor/snd_hda_macbookpro"
fi
PINNED=$(awk -F= '/^UPSTREAM_COMMIT=/ {print $2}' "$VENDOR/UPSTREAM")
echo "Using our reviewed copy of the driver (upstream commit ${PINNED:0:7})"

if [ -x "$HERE/check-upstream-cs8409.sh" ] && [ -f "$HERE/../vendor/snd_hda_macbookpro/UPSTREAM" ]; then
  step "Checking upstream for changes (informational)"
  "$HERE/check-upstream-cs8409.sh" || true
fi

kver_full=$(uname -r)
kver=${kver_full%%-*}

case "$os" in
  ubuntu)
    step "Installing build tools, kernel headers and Ubuntu's kernel source ($kver)"
    apt-get update
    apt-get install -y build-essential dkms wget patch bzip2 xz-utils "linux-headers-$kver_full" \
      || die "could not install the build tools or kernel headers"
    apt-get install -y "linux-source-$kver" \
      || die "no linux-source-$kver package: HWE and custom kernels aren't supported"
    ;;
  rhel|rocky)
    step "Turning on the extra repositories DKMS needs (CodeReady Builder and EPEL)"
    if [ "$os" = rhel ]; then
      subscription-manager status >/dev/null 2>&1 || rhc status >/dev/null 2>&1 \
        || die "this RHEL system isn't registered: run 'sudo rhc connect' first"
      subscription-manager repos --enable "codeready-builder-for-rhel-10-$(uname -m)-rpms"
      dnf install -y https://dl.fedoraproject.org/pub/epel/epel-release-latest-10.noarch.rpm
    else
      dnf install -y epel-release
      crb enable
    fi
    step "Installing build tools and kernel headers for $kver_full"
    dnf install -y gcc make wget patch tar xz bzip2 cpio elfutils-libelf-devel dkms dnf-plugins-core \
      "kernel-devel-$kver_full" "kernel-headers" \
      || die "could not install the build tools or kernel-devel-$kver_full (update and reboot into the newest kernel, then retry)"

    # Red Hat's 6.12 kernels carry the newer (6.17+) sound code, so the driver
    # is built from this kernel's own source, not kernel.org's.
    step "Downloading this kernel's own source (kernel-${kver_full%.*}.src.rpm)"
    srcrepo=baseos-source
    if [ "$os" = rhel ]; then
      srcrepo="rhel-10-for-$(uname -m)-baseos-source-rpms"
      subscription-manager repos --enable "$srcrepo" >/dev/null
    fi
    ksrc=$(mktemp -d)
    ( cd "$ksrc" && dnf download -q --source --enablerepo="$srcrepo" "kernel-${kver_full%.*}" ) \
      || die "could not download the source of kernel ${kver_full%.*}"
    ( cd "$ksrc" && rpm2cpio ./kernel-*.src.rpm | cpio -idm --quiet 'linux-*.tar.xz' ) \
      || die "could not unpack the kernel source package"
    tarball=$(ls "$ksrc"/linux-*.tar.xz)
    top=$(basename "$tarball" .tar.xz)   # the source package's tarball unpacks into a folder of the same name
    tar -xJf "$tarball" -C "$ksrc" "$top/sound/hda" || die "this kernel's source has no sound/hda"
    mkdir -p "$ksrc/saved"
    tar -cJf "$ksrc/saved/sound-hda-$kver_full.tar.xz" -C "$ksrc/$top/sound/hda" .
    ;;
esac

step "Copying the driver to $DEST (root-owned)"
if [ -f "$DEST/dkms.sh" ]; then
  # an earlier install (possibly an upstream git clone): remove its DKMS module first
  ( cd "$DEST" && bash dkms.sh -r ) >/dev/null 2>&1 || true
fi
rm -rf "$DEST"
mkdir -p "$DEST"
cp -R "$VENDOR"/. "$DEST"/
# Our pre-build step (see scripts/driver-compat/dkms-prebuild.sh)
cp "$HERE/driver-compat/dkms-prebuild.sh" "$HERE/driver-compat/jacktbl-list.sed" "$DEST"/
sed -i 's|^PRE_BUILD=.*|PRE_BUILD="dkms-prebuild.sh -k $kernelver"|' "$DEST/dkms.conf"
if [ -n "${ksrc:-}" ]; then
  mkdir -p "$DEST/kernel-source"
  cp "$ksrc"/saved/*.tar.xz "$DEST/kernel-source/"
  rm -rf "$ksrc"
fi
chown -R root:root "$DEST"
chmod -R go-w "$DEST"

step "Building and installing with DKMS (the first step can take several minutes)"
rm -f "/lib/modules/$kver_full/updates/codecs/cirrus/snd-hda-codec-cs8409.ko"
( cd "$DEST" && bash dkms.sh ) || true
installed=$(modinfo -k "$kver_full" -n snd_hda_codec_cs8409 2>/dev/null || true)
case "$installed" in
  */updates/*|*/extra/*) echo "Installed: $installed" ;;
  *) die "the driver didn't build or install. Build log: /var/lib/dkms/snd_hda_macbookpro/0.1/build/make.log" ;;
esac

echo
echo "Done. Reboot to load the driver:  sudo reboot"
echo "Then validate the baseline:       $HERE/validate-mac-audio.sh"
credits
