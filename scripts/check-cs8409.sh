#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 Shea's Tech, LLC — Learn Linux for Work
# https://mac.learnlinuxforwork.com
#
# check-cs8409.sh — read-only check: does this Mac have the CS8409 silent-speaker
# problem, and which driver is loaded right now? Changes nothing. No root needed.

set -u

ok()   { printf '  \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }
bad()  { printf '  \033[31m✘\033[0m %s\n' "$*"; }

echo "Linux-on-Mac: CS8409 speaker check"
echo

model=$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo unknown)
echo "Mac model: $model"
case "$model" in
  iMac18,1|iMac18,2|iMac18,3|iMac19,1|MacBookPro13,*|MacBookPro14,*) ok "model is one the driver supports" ;;
  *) warn "model not in the supported list (iMac18,x / 19,1, MacBookPro13,x / 14,x)" ;;
esac

codec_file=""
for f in /proc/asound/card*/codec#*; do
  [ -r "$f" ] && grep -q 'Cirrus Logic CS8409' "$f" && codec_file=$f && break
done
if [ -z "$codec_file" ]; then
  bad "no Cirrus Logic CS8409 codec found: this guide does not apply"
  exit 1
fi
subsys=$(awk '/^Subsystem Id:/{print $3; exit}' "$codec_file")
echo "Codec: Cirrus Logic CS8409, subsystem $subsys ($codec_file)"
case "$subsys" in
  0x106b0e00|0x106b0f00|0x106b1000|0x106b3300|0x106b3600|0x106b3900) ok "subsystem ID is supported by the Apple driver" ;;
  0x106b*) warn "Apple subsystem ID not in the driver's list: it may refuse to load" ;;
  *) warn "not an Apple subsystem ID: the stock kernel driver should already handle it" ;;
esac

echo
mod_path=$(modinfo -n snd_hda_codec_cs8409 2>/dev/null || echo "not found")
echo "Driver file that loads: $mod_path"
case "$mod_path" in
  */updates/dkms/*) ok "the Apple (DKMS) driver is installed" ;;
  */kernel/sound/*) warn "the stock kernel driver is in use: built-in speakers will be silent" ;;
  *) warn "could not find the snd_hda_codec_cs8409 module" ;;
esac

if journalctl -k -b --no-pager 2>/dev/null | grep -q 'trying APPLE'; then
  ok "kernel log: the driver switched to its Apple setup this boot"
elif [ "$(id -u)" -ne 0 ] && ! journalctl -k -b --no-pager >/dev/null 2>&1; then
  warn "can't read the kernel log as this user (try with sudo to see more)"
fi

echo
if command -v wpctl >/dev/null 2>&1; then
  vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || true)
  echo "Default output volume: ${vol:-unknown}"
  case "$vol" in *MUTED*) warn "the output is muted: unmute it first" ;; esac
fi

echo
echo "Next: if the stock driver is in use, run install-cs8409-driver.sh (see the guide)."
