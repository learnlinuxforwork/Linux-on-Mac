#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# linux-postinstall.sh — run once in the INSTALLED Linux (Ubuntu LTS or Rocky
# Linux 10+) on an Intel Mac, with sudo. Updates the system and sets up the
# Mac hardware: firmware, fan control, Broadcom Wi-Fi, and checks for the
# FaceTime camera and Cirrus CS8409 speakers (which have their own guides).
#
#   sudo ./linux-postinstall.sh             do it
#   sudo ./linux-postinstall.sh --dry-run   show what it would do
#   sudo ./linux-postinstall.sh --force     run even if this doesn't look like a Mac

set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-linux-on-mac.sh
. "$HERE/lib-linux-on-mac.sh"

DRY=no; FORCE=no
for a in "$@"; do
  case "$a" in --dry-run) DRY=yes ;; --force) FORCE=yes ;; *) die "unknown argument: $a" ;; esac
done
run() { if [ "$DRY" = yes ]; then echo "  [dry run] $*"; else "$@"; fi; }

[ "$(uname -s)" = Linux ] || die "run this in the installed Linux"
[ "$(id -u)" -eq 0 ] || die "run it with sudo: sudo $0"
. /etc/os-release
case " ${ID:-} ${ID_LIKE:-} " in
  *" ubuntu "*) FAMILY=ubuntu ;;
  *" rhel "*|*" rocky "*) FAMILY=rocky ;;
  *) die "supported: Ubuntu LTS and Rocky Linux 10+ (this is ${PRETTY_NAME:-unknown})" ;;
esac
vendor=$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null || echo unknown)
model=$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)
case "$vendor" in
  *Apple*) ;;
  *) [ "$FORCE" = yes ] || die "this isn't a Mac (vendor: $vendor). Use --force to run it anyway." ;;
esac

echo "Linux-on-Mac: post-install setup for $model on ${PRETTY_NAME:-Linux}"
pci=$(lspci -nn 2>/dev/null || true)

step "1. Updating the system"
if [ "$FAMILY" = ubuntu ]; then
  run apt-get update
  run env DEBIAN_FRONTEND=noninteractive apt-get full-upgrade -y
  run env DEBIAN_FRONTEND=noninteractive apt-get install -y linux-firmware efibootmgr pciutils
else
  run dnf -y upgrade --refresh
  run dnf install -y epel-release
  run /usr/bin/crb enable 2>/dev/null || run dnf config-manager --set-enabled crb || true
  run dnf install -y linux-firmware efibootmgr pciutils
fi

step "2. Fan control (mbpfan)"
if [ "$FAMILY" = ubuntu ]; then
  run apt-get install -y mbpfan && run systemctl enable --now mbpfan && ok "mbpfan running"
else
  if run dnf install -y mbpfan 2>/dev/null; then run systemctl enable --now mbpfan; ok "mbpfan running"
  else warn "mbpfan isn't packaged for this Rocky release; the Mac's firmware still controls the fans"; fi
fi

step "3. Wi-Fi"
if printf '%s' "$pci" | grep -qiE '14e4:(43a0|43b1|4331|4353|4357|43a3)'; then
  # BCM4360 / BCM4352 / older: needs Broadcom's proprietary 'wl' driver
  warn "Broadcom Wi-Fi that needs the proprietary 'wl' driver"
  if [ "$FAMILY" = ubuntu ]; then
    run apt-get install -y bcmwl-kernel-source && ok "wl driver installed (restart to use it)"
  else
    warn "Rocky Linux: enable RPM Fusion (nonfree tainted) and install 'akmod-wl', or use Ethernet / a USB Wi-Fi adapter"
  fi
elif printf '%s' "$pci" | grep -qiE '14e4:43ba|14e4:4464|14e4:4425'; then
  ok "Broadcom Wi-Fi supported by the built-in brcmfmac driver (firmware from linux-firmware)"
else
  ok "no Broadcom Wi-Fi needing extra drivers found"
fi

step "4. FaceTime HD camera"
if printf '%s' "$pci" | grep -qi '14e4:1570'; then
  warn "PCIe FaceTime HD camera found: it needs the community 'facetimehd' driver"
  echo "    https://github.com/patjak/facetimehd (DKMS). Optional; review it before installing."
else
  ok "no PCIe FaceTime camera needing an extra driver (USB cameras work as-is)"
fi

step "5. Built-in speakers (Cirrus CS8409)"
if grep -qs 'Cirrus Logic CS8409' /proc/asound/card*/codec#*; then
  warn "CS8409 audio chip: the built-in speakers stay silent with the stock driver"
  if [ "$FAMILY" = ubuntu ]; then
    echo "    Fix: sudo $HERE/install-cs8409-driver.sh   (guide: $LOM_SITE/#problem)"
  else
    echo "    The scripted fix is Ubuntu-only; see $LOM_SITE/#problem for the manual steps"
  fi
else
  ok "no CS8409 chip: speakers should work"
fi

step "6. Display"
echo "  On Retina screens, set Settings → Displays → Scale to 200% if text is tiny."

step "7. Start-up"
echo "  Make the Mac start straight into Linux (no EFI Boot / installer screen):"
echo "    sudo $HERE/linux-fix-boot.sh"

echo
ok "post-install setup done. Restart: sudo reboot"
